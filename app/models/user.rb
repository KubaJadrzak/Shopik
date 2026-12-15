# frozen_string_literal: true
# typed: strict

class User < ApplicationRecord

  # Devise modules
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable

  has_one :cart, dependent: :destroy
  has_many :orders, dependent: :destroy
  has_many :saved_payment_methods, dependent: :destroy

  has_many :payments, through: :orders

  after_create :create_cart!

  delegate :cart_items, to: :cart

  broadcasts_refreshes

  #: -> BigDecimal
  def cart_quantity
    cart_items.sum(:quantity)
  end
end
