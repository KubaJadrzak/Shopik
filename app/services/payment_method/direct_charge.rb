# typed: strict
# frozen_string_literal: true

module PaymentMethod
  # Sent to Espago as a finished charge, rather than as a page where the customer still has to pay.
  # @abstract
  class DirectCharge < Base
    # @override
    #: -> bool
    def direct_charge? = true

    # @override
    #: (::Payment payment, String? payment_means) -> EspagoClient::Request::Charge::Create
    def charge_request(payment, payment_means)
      EspagoClient::Request::Charge::Create.new(env: Shopik.espago_env) do |body|
        body.amount = payment.amount
        body.currency = payment.currency
        body.description = payment.public_id
        body.external_id = payment.public_id
        body.positive_url = positive_url(payment)
        body.negative_url = negative_url(payment)
        body.channel = payment.espago_channel
        body.cof = payment.cof
        pay_with(body, payment_means)
      end
    end

    # @override
    #: -> Symbol
    def action = :create_charge

    private

    # @abstract
    #: (EspagoClient::Request::Charge::Create::Body body, String? payment_means) -> void
    def pay_with(body, payment_means) = super
  end
end
