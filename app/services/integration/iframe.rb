# typed: strict
# frozen_string_literal: true

module Integration
  class Iframe < DirectCharge
    # @override
    #: -> String
    def name = 'iframe'

    # @override
    #: -> String
    def label = 'iFrame (legacy)'

    # @override
    #: -> Symbol
    def payment_method = :card

    # @override
    #: -> bool
    def saves_cards? = true

    # @override
    #: (::Order, PaymentForm) -> String?
    def payment_means(_order, form) = form.card_token

    private

    # @override
    #: -> String
    def channel = 'elavon_cc'

    # @override
    #: (EspagoClient::Request::Charge::Create::Body body, String? payment_means) -> void
    def pay_with(body, payment_means)
      body.card = payment_means
    end
  end
end
