# frozen_string_literal: true
# typed: strict

class User < ApplicationRecord
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable

  has_and_belongs_to_many :cart_products, class_name: 'Product', join_table: :cart_products
  has_many :orders
  has_many :cards, dependent: :destroy

  has_many :payments, through: :orders

  before_destroy :keep_only_paid_orders

  broadcasts_refreshes

  #: -> Hash[Product, Integer]
  def cart_quantities
    cart_products.tally
  end

  #: -> BigDecimal
  def cart_total_price
    cart_products.sum(BigDecimal(0), &:price)
  end

  #: -> ::Order?
  def place_order
    with_lock do
      next if cart_products.empty?

      order_items = cart_products.map { |product| ::OrderItem.new(product:, price: product.price) }
      order = orders.create!(total_price: cart_total_price, ordered_at: Time.current, order_items:)
      cart_products.clear
      order
    end
  end

  private

  # A shop has to keep its payment records, but their Espago History holds the cardholder's name (ADR 0007).
  #: -> void
  def keep_only_paid_orders
    ::Response.where(payment: payments).delete_all
    ::Request.where(payment: payments).delete_all
    orders.where.not(id: ::Order.paid_for).destroy_all
    orders.update_all(user_id: nil)
  end
end
