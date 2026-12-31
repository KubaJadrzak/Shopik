# typed: strict
# frozen_string_literal: true

class OrdersController < ApplicationController
  include Errors::OrderErrors

  before_action :authenticate_user!
  before_action :ensure_cart_has_items, only: :create

  #: -> void
  def show
    order = find_order
    ::Processor::Charge::CheckPayments.new(order.payments.should_be_checked).process_later

    render Views::Orders::Show.new(order:)
  end

  #: -> void
  def create
    order = current_user.orders.new(
      total_price: current_user.cart_total_price,
      ordered_at:  Time.current,
    )
    order.build_order_items(current_user.cart_products)

    order_error! unless order.save

    current_user.cart_products.clear
    redirect_to new_payment_path(order_number: order.public_id)
  end

  #: -> void
  def retry_payment
    order = find_order
    order_error! unless order.payable?

    order.payments.select(&:unfinished?).each { |payment| ::Processor::Charge::Discard.new(payment).process }

    if order.accepts_payment?
      redirect_to new_payment_path(order_number: order.public_id)
    elsif order.payable?
      redirect_to order_path(order), alert: 'Your last payment is still being processed. Please try again in a few minutes!'
    else
      redirect_to order_path(order), notice: 'Your last payment went through, so there is nothing left to pay!'
    end
  end

  private

  #: -> ::Order
  def find_order
    current_user.orders.includes(order_items: %i[product returns]).find_by(public_id: params[:public_id]) || order_error!
  end

  #: -> void
  def ensure_cart_has_items
    order_error! if current_user.cart_products.empty?
  end
end
