# typed: strict
# frozen_string_literal: true

module PaymentMethod
  class SecureWebPage < Base
    # @override
    #: -> bool
    def saves_cards? = true

    # @override
    #: (::Payment, String?) -> EspagoClient::Request::Charge::RegisterSecureWebPage
    def charge_request(payment, _payment_means)
      EspagoClient::Request::Charge::RegisterSecureWebPage.new(env: Shopik.espago_env) do |body|
        body.amount = payment.amount
        body.currency = payment.currency
        body.kind = payment.kind
        body.title = payment.public_id
        body.description = payment.public_id
        body.positive_url = positive_url(payment)
        body.negative_url = negative_url(payment)
        body.cof = payment.cof
      end
    end

    # @override
    #: -> Symbol
    def action = :register_web_page
  end
end
