# frozen_string_literal: true
# typed: strict

class Order < ApplicationRecord
  DELIVERY_TIME = 1.day #: ActiveSupport::Duration
  RETURN_PERIOD = 14.days #: ActiveSupport::Duration

  belongs_to :user, touch: true
  has_many :order_items, dependent: :destroy
  has_many :payments, -> { order(created_at: :desc) }, dependent: :destroy
  has_many :returns, -> { order(created_at: :desc) }, dependent: :destroy

  validates :total_price, presence: true
  validates :ordered_at, presence: true

  before_create :generate_public_id

  broadcasts_refreshes

  #: -> String
  def to_param
    public_id
  end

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
    (!executed_payment.nil? && !delivered?) || returns.any?(&:unfinished?)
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

  # Locks the order, so that two requests at the same moment can't both start a payment.
  #: (**untyped) -> ::Payment?
  def start_payment(**attributes)
    with_lock { payments.create!(state: 'new', **attributes) if payable? }
  end

  #: -> bool
  def payable?
    cancelled_at.nil? && payments.all?(&:failed?)
  end

  #: -> bool
  def retryable?
    cancelled_at.nil? && payments.none?(&:successful?)
  end

  #: -> bool
  def cancellable?
    payment = executed_payment
    if payment then payment.reversable?
    else cancelled_at.nil? && payments.none?(&:successful?)
    end
  end

  #: -> bool
  def returnable?
    until_time = returnable_until
    delivered? && !until_time.nil? && Time.current < until_time && returnable_items.any?
  end

  # Locks the order, so that two requests at the same moment can't return one item twice.
  #: (Array[String] order_item_ids) -> ::Return?
  def start_return(order_item_ids)
    with_lock do
      items = returnable_items.select { |item| order_item_ids.include?(item.id.to_s) }
      returns.create!(amount: items.sum(BigDecimal(0), &:price), order_items: items) if items.any?
    end
  end

  private

  #: -> void
  def generate_public_id
    self.public_id = "order_#{SecureRandom.uuid}"
  end
end
