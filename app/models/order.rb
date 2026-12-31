# frozen_string_literal: true
# typed: strict

class Order < PublicIdRecord
  DELIVERY_TIME = 1.day #: ActiveSupport::Duration
  RETURN_PERIOD = 14.days #: ActiveSupport::Duration

  belongs_to :user, touch: true, optional: true
  has_many :order_items, dependent: :destroy
  has_many :payments, -> { order(created_at: :desc) }, dependent: :destroy
  has_many :returns, -> { order(created_at: :desc) }, dependent: :destroy

  # Also the orders whose money was given back later.
  scope :paid_for, -> { where(id: ::Payment.successful.select(:order_id)) }

  validates :total_price, presence: true
  validates :ordered_at, presence: true

  broadcasts_refreshes

  #: -> String
  def state
    if cancelled? then 'Cancelled'
    elsif order_items.all?(&:returned?) then 'Returned'
    elsif order_items.any?(&:returned?) then 'Partially Returned'
    elsif delivered? then 'Delivered'
    elsif shipped? then 'Shipped'
    elsif executed_payment then 'Preparing for Shipment'
    elsif payments.any?(&:unfinished?) then 'Payment in Progress'
    else 'Unpaid'
    end
  end

  #: -> bool
  def cancelled? = !cancelled_at.nil? || payments.any?(&:reversed?)

  # Shopik ships an order when Espago settles its payment (ADR 0006).
  #: -> ActiveSupport::TimeWithZone?
  def shipped_at = executed_payment&.settled_at

  #: -> ActiveSupport::TimeWithZone?
  def delivered_at
    shipped = shipped_at
    shipped + DELIVERY_TIME if shipped
  end

  #: -> bool
  def shipped? = !shipped_at.nil?

  #: -> bool
  def delivered?
    delivered = delivered_at
    !delivered.nil? && delivered <= Time.current
  end

  #: -> bool
  def awaiting_delivery_or_refund?
    (!executed_payment.nil? && !delivered?) || returns.any?(&:refund_unfinished?)
  end

  #: -> ActiveSupport::TimeWithZone?
  def returnable_until
    delivered = delivered_at
    delivered + RETURN_PERIOD if delivered
  end

  #: -> Array[::OrderItem]
  def returnable_items = order_items.select(&:returnable?)

  #: -> ::Payment?
  def last_payment
    payments.first
  end

  #: -> ::Payment?
  def executed_payment
    payments.find(&:executed?)
  end

  #: (Enumerable[Product] products) -> void
  def build_order_items(products)
    products.each { |product| order_items.build(product:, price: product.price) }
  end

  #: (Integration::Base integration, ?card: ::Card?, ?save_card: bool?) -> ::Payment?
  def start_payment(integration, card: nil, save_card: false)
    with_lock do
      if accepts_payment?
        payments.create!(
          state:          'new',
          amount:         total_price,
          integration:    integration.name,
          payment_method: integration.payment_method,
          card:,
          cof:            (:storing if save_card && integration.saves_cards?),
        )
      end
    end
  end

  #: -> void
  def cancel
    with_lock { update!(cancelled_at: Time.current) if accepts_payment? }
  end

  #: -> bool
  def accepts_payment? = !cancelled? && payments.all?(&:failed?)

  #: -> bool
  def payable? = !cancelled? && payments.none?(&:successful?)

  #: -> bool
  def cancellable? = payable? || payments.any?(&:reversable?)

  #: -> bool
  def returnable?
    until_time = returnable_until
    delivered? && !until_time.nil? && Time.current < until_time && returnable_items.any?
  end

  #: (Array[String] order_item_ids) -> ::Return?
  def start_return(order_item_ids)
    with_lock do
      items = returnable_items.select { |item| order_item_ids.include?(item.id.to_s) }
      returns.create!(amount: items.sum(BigDecimal(0), &:price), order_items: items) if items.any?
    end
  end

  private

  # @override
  #: -> String
  def public_id_prefix = 'order'
end
