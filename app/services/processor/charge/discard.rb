# typed: strict
# frozen_string_literal: true

module Processor
  module Charge
    class Discard < Base
      # @override
      #: -> EspagoClient::Response[EspagoClient::Model::Charge]?
      def process
        Check.new(@payment).process unless @payment.espago_charge_id

        charge_id = @payment.espago_charge_id
        return unless charge_id && @payment.unfinished?

        request = EspagoClient::Request::Charge::Discard.new(env: Shopik.espago_env, charge_id:)
        response = send_request(request, action: :discard_charge, charge_details: false)
        Check.new(@payment).process unless response.request_succeeded?

        response
      end
    end
  end
end
