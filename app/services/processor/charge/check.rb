# typed: strict
# frozen_string_literal: true

module Processor
  module Charge
    class Check
      #: (::Payment) -> void
      def initialize(payment)
        @payment = payment
      end

      #: -> EspagoClient::Response[EspagoClient::Model::Charge]?
      def process
        charge_id = @payment.espago_payment_id
        return unless charge_id

        response = EspagoClient::Request::Charge::Get.new(env: Shopik.espago_env, charge_id:).call.response

        StateManager.new(@payment, response).process

        response
      end
    end
  end
end
