# typed: strict
# frozen_string_literal: true

module Processor
  module Charge
    class Check < Base
      # Espago may still be working on a request it didn't answer, so a missing charge proves nothing until this much later.
      LOOKUP_PERIOD = 5.minutes #: ActiveSupport::Duration

      # @override
      #: -> EspagoClient::Response[EspagoClient::Model::Charge]?
      def process
        charge_id = @payment.espago_charge_id

        if charge_id
          send_request(EspagoClient::Request::Charge::Get.new(env: Shopik.espago_env, charge_id:), action: :check_charge)
        elsif @payment.unfinished?
          find_charge
        end
      end

      private

      #: -> EspagoClient::Response[EspagoClient::Model::Charge]?
      def find_charge
        response = look_up if @payment.direct_charge?
        save_state_without_charge('refused') if no_charge?(response) && @payment.created_at <= LOOKUP_PERIOD.ago

        response
      end

      #: -> EspagoClient::Response[EspagoClient::Model::Charge]
      def look_up
        request = EspagoClient::Request::Charge::GetByExternalId.new(env: Shopik.espago_env, external_id: @payment.public_id)

        send_request(request, action: :find_charge)
      end

      # Espago ignores the external_id of Secure Web Page and iFrame 3.0 charges, but without an answer the customer had nowhere to pay.
      #: (EspagoClient::Response[EspagoClient::Model::Charge]? response) -> bool
      def no_charge?(response)
        response.nil? || response.http_status == 404
      end
    end
  end
end
