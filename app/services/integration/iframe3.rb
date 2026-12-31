# typed: strict
# frozen_string_literal: true

module Integration
  class Iframe3 < Base
    # @override
    #: -> String
    def name = 'iframe3'

    # @override
    #: -> String
    def label = 'iFrame 3.0'

    # @override
    #: -> Symbol
    def action = :start_iframe3

    # @override
    #: -> bool
    def saves_cards? = true

    # @override
    #: (::Payment, String?) -> EspagoClient::Request::Charge::Init
    def charge_request(payment, _payment_means)
      EspagoClient::Request::Charge::Init.new(env: Shopik.espago_env) do |body|
        body.amount = payment.amount
        body.currency = payment.currency
        body.description = payment.public_id
        body.cof = payment.cof
      end
    end
  end
end
