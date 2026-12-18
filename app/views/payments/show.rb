# typed: strict
# frozen_string_literal: true

# A payment with its history of Espago requests and responses.
class Views::Payments::Show < Views::Base
  #: (payment: ::Payment) -> void
  def initialize(payment:)
    @payment = payment
  end

  #: -> void
  def view_template
    div(class: 'd-flex flex justify-content-end mb-4') do
      a(class: 'btn btn-primary me-2', href: order_path(@payment.order)) { 'Back to Order' }
    end
    render Components::PaymentCard.new(payment: @payment)
    render Components::PaymentHistory.new(payment: @payment)
  end
end
