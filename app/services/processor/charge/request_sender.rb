# typed: strict
# frozen_string_literal: true

module Processor
  module Charge
    class RequestSender
      #: (::Payment payment) -> void
      def initialize(payment)
        @payment = payment
      end

      #: [R] (EspagoClient::Request::Base[untyped, R & EspagoClient::Response[untyped]] espago_request, action: Symbol) -> (R & EspagoClient::Response[untyped])
      def process(espago_request, action:)
        request = save_request(espago_request, action)
        response = espago_request.call.response
        save_response(request, response)

        response
      end

      private

      #: (EspagoClient::Request::Base[untyped, untyped] espago_request, Symbol action) -> ::Request
      def save_request(espago_request, action)
        @payment.requests.create!(
          action:,
          http_method: espago_request.http_method,
          path:        espago_request.path,
          raw_body:    espago_request.body&.to_json,
        )
      end

      #: (::Request request, EspagoClient::Response[untyped] response) -> void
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
