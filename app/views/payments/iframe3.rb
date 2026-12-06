# typed: strict
# frozen_string_literal: true

# Hosts the Espago iFrame 3.0 while a payment is being processed.
class Views::Payments::Iframe3 < Views::Base
  #: (payment: ::Payment, public_key: String) -> void
  def initialize(payment:, public_key:)
    @payment = payment
    @public_key = public_key
  end

  #: -> void
  def view_template
    render Components::Iframe3Controller.new(
      public_key:           @public_key,
      espago_payment_id:    @payment.espago_payment_id,
      espago_payment_token: @payment.espago_payment_token,
    ) do
      div { p { 'Your payment is being processed...' } }
    end
  end
end
