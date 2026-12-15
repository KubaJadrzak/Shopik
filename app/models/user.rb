# frozen_string_literal: true
# typed: strict

class User < ApplicationRecord

  # Devise modules
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable

  has_and_belongs_to_many :cart_products, class_name: 'Product', join_table: :cart_products
  has_many :orders, dependent: :destroy
  has_many :saved_payment_methods, dependent: :destroy

  has_many :payments, through: :orders

  broadcasts_refreshes

  #: -> Hash[Product, Integer]
  def cart_quantities
    cart_products.tally
  end

  #: -> BigDecimal
  def cart_total_price
    cart_products.sum(BigDecimal(0), &:price)
  end
end
