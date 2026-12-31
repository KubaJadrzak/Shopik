# typed: strict
# frozen_string_literal: true

module Processor
  module Charge
    # @abstract
    class Base
      #: (::Payment) -> void
      def initialize(payment)
        @payment = payment
      end

      # @abstract
      #: -> EspagoClient::Response[EspagoClient::Model::Charge]?
      def process = super

      private

      #: (EspagoClient::Request::Base[untyped, EspagoClient::Response::Charge] request, action: Symbol) -> EspagoClient::Response::Charge
      def send_request(request, action:)
        response = RequestSender.new(@payment).process(request, action:)
        RequestManager.new(@payment, response).process
        response
      end

      # For answers without a charge. Takes a lock, because a back request or a job may have found the charge in the meantime.
      #: (String state) -> void
      def save_state_without_charge(state)
        @payment.with_lock { @payment.update!(state:) unless @payment.espago_charge_id }
      end
    end
  end
end
