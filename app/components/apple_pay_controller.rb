# typed: strict
# frozen_string_literal: true

module Components
  # Shows the Apple Pay button (real or simulated) which opens `Components::ApplePayModal`.
  class ApplePayController < Controller
    self.controller_name = 'apple-pay'

    # @override
    #: -> void
    def view_template
      div(id: 'apple-pay-button', data: { controller: self.class.controller_name })
    end
  end
end
