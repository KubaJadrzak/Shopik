# typed: strict
# frozen_string_literal: true

module Processor
  module Charge
    module RequestBuilder
      class InitCharge < Base
        # @override
        #: -> EspagoClient::Request::Charge::Init
        def build
          EspagoClient::Request::Charge::Init.new(env: Shopik.espago_env) do |b|
            b.amount = @payment.amount
            b.currency = @payment.currency
            b.description = @payment.public_id
            b.cof = @payment.cof
          end
        end

        # @override
        #: -> Symbol
        def action = :start_iframe3
      end
    end
  end
end
