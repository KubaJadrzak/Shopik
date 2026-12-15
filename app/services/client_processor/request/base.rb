# typed: strict
# frozen_string_literal: true

module ClientProcessor
  module Request
    # @abstract
    class Base
      #: ::SavedPaymentMethod?
      attr_reader :saved_payment_method

      #: ::ClientProcessor::Response?
      attr_accessor :response

      #: (::SavedPaymentMethod) -> void
      def initialize(saved_payment_method)
        @saved_payment_method = saved_payment_method
      end

      #: -> ::ClientProcessor::Response
      def process
        base = ::EspagoClient.new.send(url, method: method, body: request)
        response = ::ClientProcessor::Response.build(base)
        response.saved_payment_method = @saved_payment_method
        response.type = type
        @response = response
      end

      # @abstract
      #: -> String
      def url; end

      # @abstract
      #: -> Symbol
      def method; end

      # @abstract
      #: -> Symbol
      def type; end

      # @abstract
      #: -> Hash[Symbol, untyped]?
      def request; end
    end
  end
end
