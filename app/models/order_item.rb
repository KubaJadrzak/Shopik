# frozen_string_literal: true
# typed: strict

class OrderItem < ApplicationRecord
  belongs_to :order
  belongs_to :product
  has_many :return_items, dependent: :destroy
  has_many :returns, through: :return_items, source: :order_return

  validates :price, presence: true

  delegate :title, to: :product

  #: -> bool
  def returned? = returns.any?(&:refunded?)

  #: -> bool
  def returnable? = returns.all?(&:refund_failed?)
end
