# typed: strict
# frozen_string_literal: true

module Integration
  # @abstract
  class EspagoPage < Base
    # The customer picks it on the page.
    # @override
    #: -> nil
    def payment_method = nil

    # @override
    #: (::Order, PaymentForm) -> nil
    def payment_means(_order, _form) = nil

    # @override
    #: -> bool
    def saves_cards? = true
  end
end
