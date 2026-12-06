# typed: strict
# frozen_string_literal: true

class OrdersController < ApplicationController
  include Errors::OrderErrors

  before_action :authenticate_user!
  before_action :ensure_cart_has_items, only: %i[new create]
  before_action :set_order, only: %i[show retry_payment cancel return]

  #: -> void
  def new
    render Views::Orders::New.new(order: Order.new, email: current_user.email)
  end

  #: -> void
  def show
    order = @order
    raise order_error! unless order

    render Views::Orders::Show.new(order:)
  end

  #: -> void
  def create
    @order = current_user.orders.new(
      email:            order_params[:email],
      shipping_address: order_params[:shipping_address],
      total_price:      current_user.cart.total_price,
      state:            'New',
      ordered_at:       Time.current,
    )
    @order.build_order_items_from_cart(current_user.cart)

    raise order_error! unless @order.save

    current_user.cart_items.destroy_all
    redirect_to new_payment_path(payable_number: @order.uuid)
  end

  #: -> void
  def retry_payment
    raise order_error! unless @order&.can_retry_payment?

    redirect_to new_payment_path(payable_number: @order.uuid)
  end

  #: -> void
  def cancel
    order = @order
    payment = order&.last_payment
    raise order_error! unless order && payment && order.can_reverse_payment?

    render Views::Orders::Cancel.new(order:, payment:)
  end

  #: -> void
  def return
    order = @order
    payment = order&.last_payment
    raise order_error! unless order && payment && order.can_refund_payment?

    render Views::Orders::Return.new(order:, payment:)
  end

  private

  #: -> void
  def set_order
    @order = Order.includes(order_items: :product).find_by(uuid: params[:uuid]) #: ::Order?
  end

  #: -> Hash[Symbol, untyped]
  def order_params
    params.require(:order).permit(:email, :shipping_address)
  end

  #: -> void
  def ensure_cart_has_items
    raise order_error! if current_user.cart.empty?
  end
end
