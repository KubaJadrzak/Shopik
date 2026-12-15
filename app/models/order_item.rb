# frozen_string_literal: true
# typed: strict

class OrderItem < ApplicationRecord
  extend T::Sig
  belongs_to :order
  belongs_to :product

  validates :quantity, presence: true
  validates :price, presence: true

  delegate :title, to: :product

  sig { returns(BigDecimal) }
  def total_price
    price * quantity
  end

end
