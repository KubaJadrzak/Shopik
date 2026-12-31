# typed: strict
# frozen_string_literal: true

class Views::Payments::Iframe3 < Views::Base
  #: (payment: ::Payment) -> void
  def initialize(payment:)
    @payment = payment
  end

  #: -> void
  def view_template
    render Components::Iframe3Controller.new(
      espago_charge_id:     @payment.espago_charge_id,
      espago_payment_token: @payment.espago_payment_token,
    ) do
      div { p { 'Your payment is being processed...' } }
    end
  end
end
