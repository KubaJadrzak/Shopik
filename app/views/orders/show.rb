# typed: strict
# frozen_string_literal: true

# An order with its payments and the actions available for it.
class Views::Orders::Show < Views::Base
  #: (order: ::Order) -> void
  def initialize(order:)
    @order = order
  end

  #: -> void
  def view_template
    turbo_stream_from @order
    buttons
    render Components::OrderCard.new(order: @order)
    render Components::PaymentsTable.new(payments: @order.payments)
    render Components::ReturnsTable.new(returns: @order.returns) if @order.returns.any?
  end

  private

  #: -> void
  def buttons
    div(class: 'd-flex flex justify-content-end mb-4') do
      a(class: 'btn btn-primary me-2', href: account_orders_path) { 'Back to Orders' }
      payment_button
      if @order.cancellable?
        button_to 'Cancel Order', order_cancellation_path(@order),
                  method: :post, class: 'btn btn-danger me-2', form: { data: { turbo_confirm: 'Cancel this order?' } }
      end
      if @order.returnable?
        a(class: 'btn btn-success', href: new_order_return_path(@order)) { 'Return Items' }
      end
    end
  end

  #: -> void
  def payment_button
    if @order.payments.empty? && @order.payable?
      a(class: 'btn btn-success me-2', href: new_payment_path(order_number: @order.public_id)) { 'Pay' }
    elsif @order.retryable?
      button_to 'Retry Payment', retry_payment_order_path(@order),
                method: :post, class: 'btn btn-success me-2', data: { turbo: false }
    end
  end
end
