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
        #: -> EspagoClient::Request::Charge::Create
        def build
          EspagoClient::Request::Charge::Create.new(env: Shopik.espago_env) do |b|
            b.amount = @payment.amount
            b.currency = @payment.currency
            b.description = @payment.public_id
            b.positive_url = positive_url
            b.negative_url = negative_url
            b.channel = @payment.espago_channel
            assign_payment_means(b)
          end
        end

        # @override
        #: -> Symbol
        def action = :create_charge

        private

        #: (EspagoClient::Request::Charge::Create::Body) -> void
        def assign_payment_means(body)
          case @payment.payment_method
          when 'iframe'
            body.card = @payment_means
            body.cof = @payment.cof
          when 'cit'
            body.client = @payment_means
            body.cof = @payment.cof
          when 'google_pay'
            body.google_pay = @payment_means
          when 'apple_pay'
            body.apple_pay = @payment_means
          end
        end
      end
    end
  end
end
