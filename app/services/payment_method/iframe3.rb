# typed: strict
# frozen_string_literal: true

module PaymentMethod
  class Iframe3 < Base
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

    # @override
    #: -> Symbol
    def action = :start_iframe3
  end
end
