# typed: strict
# frozen_string_literal: true

module Components
  # Makes a saved payment method the user's primary one, or stops it being primary.
  class PrimarySavedPaymentMethodToggleController < Controller
    self.controller_name = 'primary-saved-payment-method-toggle'

    actions :toggle

    #: (url: String) -> void
    def initialize(url:)
      @url = url
    end

    # @override
    #: { -> void } -> void
    def view_template(&)
      div(data: { controller: self.class.controller_name, self.class.value_key(:url) => @url }, &)
    end
  end
end
