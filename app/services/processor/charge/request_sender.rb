# typed: strict
# frozen_string_literal: true

module Processor
  module Charge
    class RequestSender
      #: (::Payment payment, (EspagoClient::Request::Base[untyped, EspagoClient::Response::Charge] | EspagoClient::Request::Base[untyped, EspagoClient::Response::ChargeRefund]) espago_request, action: Symbol) -> void
      def initialize(payment, espago_request, action:)
        @payment = payment
        @espago_request = espago_request
        @action = action
      end

      #: -> EspagoClient::Response[EspagoClient::Model::Charge]
      def process
        request = save_request
        response = @espago_request.call.response
        save_response(request, response)

        response
      end

      private

      #: -> ::Request
      def save_request
        @payment.requests.create!(
          action:      @action,
          http_method: @espago_request.http_method,
          path:        @espago_request.path,
          raw_body:    @espago_request.body&.to_json,
        )
      end

      #: (::Request request, EspagoClient::Response[EspagoClient::Model::Charge] response) -> void
      def save_response(request, response)
        @payment.responses.create!(
          request:,
          http_status: response.http_status,
          http_error:  response.http_error,
          raw_body:    response.raw_body,
        )
      end
    end
  end
end
