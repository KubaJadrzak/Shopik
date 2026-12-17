# typed: strict
# frozen_string_literal: true

module Processor
  module Charge
    module RequestBuilder
      class CreateCharge < Base
        #: (::Payment, (String | Hash[Symbol, untyped])?) -> void
        def initialize(payment, payment_means)
          super(payment)
          @payment_means = payment_means
        end

        # @override
        #: -> EspagoClient::Request::CreateCharge
        def build
          EspagoClient::Request::CreateCharge.new(env: Shopik.espago_env) do |b|
            b.amount = @payment.amount
            b.currency = @payment.currency
            b.description = @payment.uuid
            b.positive_url = positive_url
            b.negative_url = negative_url
            b.channel = @payment.espago_channel
            assign_payment_means(b)
          end
        end

        private

        #: (EspagoClient::Request::CreateCharge::Body) -> void
        def assign_payment_means(body)
          case @payment.payment_method
          when 'iframe'
            body.card = token
            body.cof = @payment.cof
          when 'cit'
            body.client = token
            body.cof = @payment.cof
          when 'google_pay'
            body.google_pay = wallet_payload
          when 'apple_pay'
            body.apple_pay = wallet_payload
          end
        end

        # The card token (cc_…) for iframe, or the Espago client id (cli_…) for cit.
        #: -> String?
        def token
          means = @payment_means
          means if means.is_a?(String)
        end

        # The Google Pay or Apple Pay payload, forwarded to Espago as it is.
        #: -> Hash[Symbol, untyped]?
        def wallet_payload
          means = @payment_means
          means if means.is_a?(Hash)
        end
      end
    end
  end
end
