# typed: strict
# frozen_string_literal: true

module Processor
  module Charge
    module RequestBuilder
      class InitCharge < Base
        # @override
        #: -> EspagoClient::Request::InitCharge
        def build
          EspagoClient::Request::InitCharge.new(env: Shopik.espago_env) do |b|
            b.amount = @payment.amount
            b.currency = @payment.currency
            b.description = @payment.public_id
            b.cof = @payment.cof
          end
        end
      end
    end
  end
end
