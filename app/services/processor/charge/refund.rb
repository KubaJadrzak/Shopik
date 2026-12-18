# typed: strict
# frozen_string_literal: true

module Processor
  module Charge
    class Refund
      #: (::Payment) -> void
      def initialize(payment)
        @payment = payment
      end

      # Refunds the whole amount. Returns nil without asking Espago when the payment has no Espago charge.
      #: -> EspagoClient::Response[EspagoClient::Model::Charge]?
      def process
        charge_id = @payment.espago_charge_id
        return unless charge_id

        request = EspagoClient::Request::Charge::Refund.new(env: Shopik.espago_env, charge_id:)
        response = RequestSender.new(@payment, request, action: :refund_charge).process

        RequestManager.new(@payment, response, charge_details: false).process

        response
      end
    end
  end
end
