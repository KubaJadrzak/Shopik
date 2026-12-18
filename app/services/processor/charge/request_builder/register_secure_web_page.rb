# typed: strict
# frozen_string_literal: true

module Processor
  module Charge
    module RequestBuilder
      class RegisterSecureWebPage < Base
        # @override
        #: -> EspagoClient::Request::Charge::RegisterSecureWebPage
        def build
          EspagoClient::Request::Charge::RegisterSecureWebPage.new(env: Shopik.espago_env) do |b|
            b.amount = @payment.amount
            b.currency = @payment.currency
            b.kind = @payment.kind
            b.title = @payment.public_id
            b.description = @payment.public_id
            b.positive_url = positive_url
            b.negative_url = negative_url
            b.cof = @payment.cof
          end
        end

        # @override
        #: -> Symbol
        def action = :register_web_page
      end
    end
  end
end
