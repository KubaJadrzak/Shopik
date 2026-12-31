# typed: strict
# frozen_string_literal: true

class ReturnsController < ApplicationController
  include Errors::OrderErrors

  before_action :authenticate_user!

  #: -> void
  def new
    render Views::Returns::New.new(order: find_returnable_order)
  end

  #: -> void
  def create
    order = find_returnable_order
    form = ReturnForm.from_hash(params)
    order_return = order.start_return(form.order_item_ids) if form.valid?
    return redirect_to new_order_return_path(order), alert: 'Choose the items you want to return.' unless order_return

    ::Processor::Refund::Create.new(order_return).process
    redirect_to order_path(order), refund_flash(order_return)
  end

  private

  #: -> ::Order
  def find_returnable_order
    order = current_user.orders.includes(order_items: %i[product returns]).find_by(public_id: params[:order_public_id]) #: ::Order?
    order_error! unless order&.returnable?

    order
  end

  #: (::Return) -> Hash[Symbol, String]
  def refund_flash(order_return)
    if order_return.refunded? then { notice: 'Refund successful! Your money is on its way back.' }
    elsif order_return.refund_failed? then { alert: "We couldn't refund your items. Please try again!" }
    else { alert: 'We are experiencing an issue with your refund!' }
    end
  end
end
