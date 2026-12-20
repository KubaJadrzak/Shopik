# frozen_string_literal: true
# typed: strict

class Order < ApplicationRecord
  DELIVERY_TIME = 1.day #: ActiveSupport::Duration

  belongs_to :user, touch: true
  has_many :order_items, dependent: :destroy
  has_many :payments, -> { order(created_at: :desc) }, dependent: :destroy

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
    elsif payments.any?(&:refunded?) then 'Returned'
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
    if payment then !payment.settled?
    else cancelled_at.nil? && payments.none?(&:successful?)
    end
  end

  #: -> bool
  def returnable? = delivered?

  private

  #: -> void
  def generate_public_id
    self.public_id = "order_#{SecureRandom.uuid}"
  end
end
