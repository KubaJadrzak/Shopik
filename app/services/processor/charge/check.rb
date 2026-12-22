# typed: strict
# frozen_string_literal: true

module Processor
  module Charge
    # Brings a payment up to date with its charge at Espago.
    class Check
      # Espago may still be working on a request it didn't answer, so a missing charge proves nothing until this much later.
      LOOKUP_PERIOD = 5.minutes #: ActiveSupport::Duration

      #: (::Payment) -> void
      def initialize(payment)
        @payment = payment
      end

      # Returns Espago's answer, or nil when there was nothing to ask.
      #: -> EspagoClient::Response[EspagoClient::Model::Charge]?
      def process
        charge_id = @payment.espago_charge_id

        if charge_id
          check_charge(charge_id)
        elsif @payment.unfinished?
          find_charge
        end
      end

      private

      #: (String charge_id) -> EspagoClient::Response[EspagoClient::Model::Charge]
      def check_charge(charge_id)
        request = EspagoClient::Request::Charge::Get.new(env: Shopik.espago_env, charge_id:)
        response = RequestSender.new(@payment).process(request, action: :check_charge)

        RequestManager.new(@payment, response).process
        response
      end

      #: -> EspagoClient::Response[EspagoClient::Model::Charge]?
      def find_charge
        response = look_up if @payment.direct_charge?

        if response&.request_succeeded?
          RequestManager.new(@payment, response).process
        elsif no_charge?(response) && @payment.created_at <= LOOKUP_PERIOD.ago
          @payment.update!(state: 'refused')
        end
        response
      end

      #: -> EspagoClient::Response[EspagoClient::Model::Charge]
      def look_up
        request = EspagoClient::Request::Charge::GetByExternalId.new(env: Shopik.espago_env, external_id: @payment.public_id)

        RequestSender.new(@payment).process(request, action: :find_charge)
      end

      # Espago ignores the external_id of Secure Web Page and iFrame 3.0 charges, so those can't be looked up.
      # They don't need to be: without an answer, the customer had nowhere to pay.
      #: (EspagoClient::Response[EspagoClient::Model::Charge]? response) -> bool
      def no_charge?(response)
        response.nil? || response.http_status == 404
      end
    end
  end
end
