# typed: strict
# frozen_string_literal: true

module Processor
  module Charge
    module RequestBuilder
      class CreateCharge < Base
        #: (::Payment, String?) -> void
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
            body.card = @payment_means
            body.cof = @payment.cof
          when 'cit'
            body.client = @payment_means
            body.cof = @payment.cof
          when 'google_pay'
            body.google_pay = @payment.wallet_token
          when 'apple_pay'
            body.apple_pay = @payment.wallet_token
          end
        end
      end
    end
  end
end
