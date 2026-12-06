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
  end

  private

  #: -> void
  def buttons
    div(class: 'd-flex flex justify-content-end mb-4') do
      a(class: 'btn btn-primary me-2', href: account_orders_path) { 'Back to Orders' }
      if @order.can_retry_payment?
        button_to 'Retry Payment', retry_payment_order_path(@order),
                  method: :post, class: 'btn btn-success', data: { turbo: false }
      end
      if @order.can_reverse_payment?
        a(class: 'btn btn-success', href: cancel_order_path(@order)) { 'Cancel Order' }
      end
      if @order.can_refund_payment?
        a(class: 'btn btn-success', href: return_order_path(@order), data: { turbo: 'false' }) { 'Return Order' }
      end
    end
  end
end
