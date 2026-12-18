# frozen_string_literal: true
# typed: strict

class Order < ApplicationRecord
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
    if payments.any?(&:executed?) then 'Paid'
    elsif payments.any?(&:refunded?) then 'Returned'
    elsif payments.any?(&:reversed?) then 'Cancelled'
    elsif payments.any?(&:unfinished?) then 'Payment in Progress'
    else 'Unpaid'
    end
  end

  #: -> ::Payment?
  def last_payment
    payments.first
  end

  #: -> ::Payment?
  def executed_payment
    payments.find(&:executed?)
  end

  #: (Hash[Product, Integer] quantities) -> void
  def build_order_items(quantities)
    quantities.each do |product, quantity|
      order_items.build(product:, quantity:, price: product.price)
    end
  end

  # Locks the order, so that two requests at the same moment can't both start a payment.
  #: (**untyped) -> ::Payment?
  def start_payment(**attributes)
    with_lock { payments.create!(state: 'new', **attributes) if payable? }
  end

  #: -> bool
  def payable?
    payments.all?(&:failed?)
  end

  #: -> bool
  def retryable?
    payments.none?(&:successful?)
  end

  #: -> bool
  def cancellable?
    executed_payment&.reversable? || false
  end

  #: -> bool
  def returnable?
    executed_payment&.refundable? || false
  end

  private

  #: -> void
  def generate_public_id
    self.public_id = "order_#{SecureRandom.uuid}"
  end
end
