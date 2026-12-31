# typed: strict
# frozen_string_literal: true

module Integration
  class Iframe3 < EspagoPage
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
    #: (::Payment, EspagoClient::Model::Charge) -> String?
    def next_page(payment, charge)
      Rails.application.routes.url_helpers.iframe3_payment_path(payment) if charge.new? && charge.payment_token.present?
    end
  end
end
