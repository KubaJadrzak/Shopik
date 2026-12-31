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

      #: (EspagoClient::Request::Base[untyped, EspagoClient::Response::Charge] request, action: Symbol, ?charge_details: bool) -> EspagoClient::Response::Charge
      def send_request(request, action:, charge_details: true)
        response = RequestSender.new(@payment).process(request, action:)
        RequestManager.new(@payment, response, charge_details:).process
        response
      end
    end
  end
end
