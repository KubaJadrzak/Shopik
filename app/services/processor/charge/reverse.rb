# typed: strict
# frozen_string_literal: true

module Processor
  module Charge
    class Reverse
      #: (::Payment) -> void
      def initialize(payment)
        @payment = payment
      end

      #: -> EspagoClient::Response[EspagoClient::Model::Charge]?
      def process
        charge_id = @payment.espago_charge_id
        return unless charge_id

        request = EspagoClient::Request::Charge::Reverse.new(env: Shopik.espago_env, charge_id:)
        response = RequestSender.new(@payment).process(request, action: :reverse_charge)

        RequestManager.new(@payment, response, charge_details: false).process

        response
      end
    end
  end
end
