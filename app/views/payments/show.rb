# typed: strict
# frozen_string_literal: true

# A payment with the last response received from Espago.
class Views::Payments::Show < Views::Base
  #: (payment: ::Payment) -> void
  def initialize(payment:)
    @payment = payment
  end

  #: -> void
  def view_template
    div(class: 'd-flex flex justify-content-end mb-4') do
      a(class: 'btn btn-primary me-2', href: polymorphic_url(@payment.payable)) { 'Back to Payable' }
    end
    render Components::PaymentCard.new(payment: @payment)
    div(class: 'card shadow mt-4 mb-4') do
      div(class: 'card-body') do
        h5 { 'Last Response' }
        hr
        pre { JSON.pretty_generate(@payment.json_response) }
      end
    end
  end
end
