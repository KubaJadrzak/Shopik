# typed: strict
# frozen_string_literal: true

class OrdersController < ApplicationController
  include Errors::OrderErrors

  before_action :authenticate_user!
  before_action :ensure_cart_has_items, only: :create
  before_action :set_order, only: %i[show retry_payment cancel return]

  #: -> void
  def show
    order = @order
    raise order_error! unless order

    ::Processor::Charge::CheckPayments.new(order.payments.should_be_checked).process

    render Views::Orders::Show.new(order:)
  end

  #: -> void
  def create
    @order = current_user.orders.new(
      total_price: current_user.cart_total_price,
      ordered_at:  Time.current,
    )
    @order.build_order_items(current_user.cart_quantities)

    raise order_error! unless @order.save

    current_user.cart_products.clear
    redirect_to new_payment_path(order_number: @order.public_id)
  end

  #: -> void
  def retry_payment
    order = @order
    raise order_error! unless order&.retryable?

    order.payments.select(&:unfinished?).each { |payment| ::Processor::Charge::Discard.new(payment).process }

    if order.payable?
      redirect_to new_payment_path(order_number: order.public_id)
    elsif order.retryable?
      redirect_to order_path(order), alert: 'Your last payment is still being processed. Please try again in a few minutes!'
    else
      redirect_to order_path(order), notice: 'Your last payment went through, so there is nothing left to pay!'
    end
  end

  #: -> void
  def cancel
    order = @order
    payment = order&.executed_payment
    raise order_error! unless order && payment && order.cancellable?

    render Views::Orders::Cancel.new(order:, payment:)
  end

  #: -> void
  def return
    order = @order
    payment = order&.executed_payment
    raise order_error! unless order && payment && order.returnable?

    render Views::Orders::Return.new(order:, payment:)
  end

  private

  #: -> void
  def set_order
    @order = current_user.orders.includes(order_items: :product).find_by(public_id: params[:public_id]) #: ::Order?
  end

  #: -> void
  def ensure_cart_has_items
    raise order_error! if current_user.cart_products.empty?
  end
end
