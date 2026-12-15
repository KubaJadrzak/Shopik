# frozen_string_literal: true
# typed: strict

class OrderItem < ApplicationRecord
  belongs_to :order
  belongs_to :product

  validates :quantity, presence: true
  validates :price, presence: true

  delegate :title, to: :product

  #: -> BigDecimal
  def total_price
    price * quantity
  end

end
