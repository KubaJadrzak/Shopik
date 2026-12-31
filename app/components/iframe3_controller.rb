# typed: strict
# frozen_string_literal: true

module Components
  class Iframe3Controller < Controller
    self.controller_name = 'iframe3'

    #: (public_key: String, espago_charge_id: String?, espago_payment_token: String?) -> void
    def initialize(public_key:, espago_charge_id:, espago_payment_token:)
      @public_key = public_key
      @espago_charge_id = espago_charge_id
      @espago_payment_token = espago_payment_token
    end

    # @override
    #: ?{ -> void } -> void
    def view_template(&)
      div(
        class: 'iframe3',
        data:  {
          controller: self.class.controller_name,
          self.class.value_key(:public_key)           => @public_key,
          self.class.value_key(:live)                 => Shopik.espago_live?.to_s,
          self.class.value_key(:espago_charge_id)    => @espago_charge_id.to_s,
          self.class.value_key(:espago_payment_token) => @espago_payment_token.to_s,
        },
        &
      )
    end
  end
end
