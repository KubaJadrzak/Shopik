# typed: strict
# frozen_string_literal: true

class CartsController < ApplicationController
  before_action :authenticate_user!

  #: -> void
  def show
    render Views::Carts::Show.new(user: current_user)
  end

  #: -> void
  def add_product
    current_user.cart_products << Product.find(params[:product_id])

    redirect_to root_path, notice: 'Product added to cart!'
  end

  #: -> void
  def remove_product
    current_user.cart_products.delete(current_user.cart_products.find(params[:product_id]))

    redirect_to cart_path, notice: 'Product removed from cart!'
  end
end
