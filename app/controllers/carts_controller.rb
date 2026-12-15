# frozen_string_literal: true
# typed: true

class CartsController < ApplicationController
  before_action :authenticate_user!

  def show
    render Views::Carts::Show.new(user: current_user)
  end

  def add_product
    current_user.cart_products << Product.find(params[:product_id])

    redirect_to root_path, notice: 'Product added to cart!'
  end

  def remove_product
    current_user.cart_products.delete(current_user.cart_products.find(params[:product_id]))

    redirect_to cart_path, notice: 'Product removed from cart!'
  end
end
