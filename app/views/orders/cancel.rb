# typed: strict
# frozen_string_literal: true

# Confirms cancelling an order by reversing its payment.
class Views::Orders::Cancel < Views::Base
  #: (order: ::Order, payment: ::Payment) -> void
  def initialize(order:, payment:)
    @order = order
    @payment = payment
  end

  #: -> void
  def view_template
    render Components::OrderRefundForm.new(
      order: @order,
      title: 'Cancel Order',
      url:   reverse_payment_path(@payment),
    )
  end
end
