# typed: strict
# frozen_string_literal: true

module PaymentProcessor
  class Check
    #: (::Payment) -> void
    def initialize(payment)
      @payment = payment
    end

    # Returns nil without asking Espago when the payment has no Espago charge yet.
    #: -> EspagoClient::Response[EspagoClient::Model::Charge]?
    def process
      charge_id = @payment.espago_payment_id
      return unless charge_id

      response = EspagoClient::Request::GetCharge.new(env: Shopik.espago_env, charge_id:).call

      StateManager.new(@payment, response).process

      response
    end
  end
end
