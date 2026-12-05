# frozen_string_literal: true
# typed: strict

class CartItem < ApplicationRecord
  belongs_to :cart
  belongs_to :product

  validates :quantity, numericality: { only_integer: true, greater_than: 0 }

  delegate :title, to: :product

  #: -> BigDecimal
  def unit_price
    item_product = product #: as !nil
    item_cart = cart #: as !nil

    item_product.effective_price_for(item_cart.user)
  end

  #: -> BigDecimal
  def total_price
    unit_price * quantity
  end
end
