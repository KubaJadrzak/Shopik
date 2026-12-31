# typed: strict
# frozen_string_literal: true

module Components
  class Iframe3Controller < Controller
    include Phlex::Rails::Helpers::Routes

    self.controller_name = 'iframe3'

    #: (payment: ::Payment) -> void
    def initialize(payment:)
      @payment = payment
    end

    # @override
    #: ?{ -> void } -> void
    def view_template(&)
      div(
        class: 'iframe3',
        data:  {
          controller: self.class.controller_name,
          self.class.value_key(:public_key)           => Shopik.espago_public_key,
          self.class.value_key(:live)                 => Shopik.espago_live?.to_s,
          self.class.value_key(:espago_charge_id)     => @payment.espago_charge_id.to_s,
          self.class.value_key(:espago_payment_token) => @payment.espago_payment_token.to_s,
          self.class.value_key(:finish_path)          => finish_payment_path(@payment),
        },
        &
      )
    end
  end
end
