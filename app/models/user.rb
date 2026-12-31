# frozen_string_literal: true
# typed: strict

class User < ApplicationRecord
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable

  has_and_belongs_to_many :cart_products, class_name: 'Product', join_table: :cart_products
  has_many :orders, dependent: :destroy
  has_many :cards, dependent: :destroy

  has_many :payments, through: :orders

  before_destroy :keep_paid_orders, prepend: true

  broadcasts_refreshes

  #: -> Hash[Product, Integer]
  def cart_quantities
    cart_products.tally
  end

  #: -> BigDecimal
  def cart_total_price
    cart_products.sum(BigDecimal(0), &:price)
  end

  private

  # A shop has to keep its payment records, but their Espago History holds the cardholder's name (ADR 0007).
  #: -> void
  def keep_paid_orders
    paid_orders = orders.paid_for
    paid_payments = payments.where(order: paid_orders)
    ::Response.where(payment: paid_payments).delete_all
    ::Request.where(payment: paid_payments).delete_all
    paid_orders.update_all(user_id: nil)
    orders.reset
  end
end
