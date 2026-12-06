# typed: strict
# frozen_string_literal: true

# Confirms returning an order by refunding its payment.
class Views::Orders::Return < Views::Base
  #: (order: ::Order, payment: ::Payment) -> void
  def initialize(order:, payment:)
    @order = order
    @payment = payment
  end

  #: -> void
  def view_template
    render Components::OrderRefundForm.new(
      order: @order,
      title: 'Return Order',
      url:   refund_payment_path(@payment),
    )
  end
end
