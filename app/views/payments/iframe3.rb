# typed: strict
# frozen_string_literal: true

class Views::Payments::Iframe3 < Views::Base
  #: (payment: ::Payment) -> void
  def initialize(payment:)
    @payment = payment
  end

  #: -> void
  def view_template
    render Components::Iframe3Controller.new(payment: @payment) do
      div { p { 'Your payment is being processed...' } }
    end
  end
end
