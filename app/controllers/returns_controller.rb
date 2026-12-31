# typed: strict
# frozen_string_literal: true

class ReturnsController < ApplicationController
  include Errors::OrderErrors

  before_action :authenticate_user!
  before_action :set_order

  #: -> void
  def new
    order = @order
    order_error! unless order&.returnable?

    render Views::Returns::New.new(order:)
  end

  #: -> void
  def create
    order = @order
    order_error! unless order&.returnable?

    form = ReturnForm.from_hash(params)
    order_return = order.start_return(form.order_item_ids) if form.valid?
    return redirect_to new_order_return_path(order), alert: 'Choose the items you want to return.' unless order_return

    ::Processor::Refund::Create.new(order_return).process
    redirect_to order_path(order), return_flash(order_return)
  end

  private

  #: -> void
  def set_order
    @order = current_user.orders.includes(order_items: %i[product returns]).find_by(public_id: params[:order_public_id]) #: ::Order?
  end

  #: (::Return) -> Hash[Symbol, String]
  def return_flash(order_return)
    case order_return.state
    when 'executed' then { notice: 'Return successful! Your money is on its way back.' }
    when 'rejected' then { alert: 'Return rejected!' }
    when 'refused' then { alert: "We couldn't start your return. Please try again!" }
    else { alert: 'We are experiencing an issue with your return!' }
    end
  end
end
