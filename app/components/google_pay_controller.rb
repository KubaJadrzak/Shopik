# typed: strict
# frozen_string_literal: true

module Components
  # Shows the Google Pay button and submits the payment form when it is used.
  class GooglePayController < Controller
    self.controller_name = 'google-pay'

    #: (amount: String) -> void
    def initialize(amount:)
      @amount = amount
    end

    # @override
    #: -> void
    def view_template
      div(
        data: {
          controller: self.class.controller_name,
          self.class.value_key(:amount) => @amount,
        },
      )
    end
  end
end
