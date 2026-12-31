# typed: strict
# frozen_string_literal: true

module Processor
  module Charge
    class Reverse < Base
      # @override
      #: -> EspagoClient::Response[EspagoClient::Model::Charge]?
      def process
        charge_id = @payment.espago_charge_id
        return unless charge_id

        request = EspagoClient::Request::Charge::Reverse.new(env: Shopik.espago_env, charge_id:)
        response = send_request(request, action: :reverse_charge)
        Check.new(@payment).process unless @payment.reversed?

        response
      end
    end
  end
end
