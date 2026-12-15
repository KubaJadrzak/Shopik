# typed: strict
# frozen_string_literal: true

module PaymentProcessor
  module Request
    # @abstract
    class Base
      #: ::Payment
      attr_reader :payment

      #: ::PaymentProcessor::Response?
      attr_accessor :response

      #: (payment: ::Payment, ?payment_means: (String | Hash[Symbol, String])?) -> void
      def initialize(payment:, payment_means: nil)
        @payment = payment
        @payment_means = payment_means
        @response = nil
      end

      #: -> ::PaymentProcessor::Response
      def process
        base = ::EspagoClient.new.send(url, method: method, body: request)
        response = PaymentProcessor::Response.build(base)

        response.payment = @payment
        response.type = type
        @response = response
      end

      #:  -> String
      def positive_url
        Rails.application
             .routes
             .url_helpers
             .success_payment_url(uuid: @payment.uuid)
      end

      #: -> String
      def negative_url
        Rails.application
             .routes
             .url_helpers
             .rejected_payment_url(uuid: @payment.uuid)
      end

      # @abstract
      #: -> String
      def url = super

      # @abstract
      #: -> Symbol
      def method = super

      # @abstract
      #: -> Symbol
      def type = super

      # @abstract
      #: -> Hash[Symbol, untyped]?
      def request = super
    end
  end
end
