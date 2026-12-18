# typed: strict
# frozen_string_literal: true

module Processor
  module Charge
    module RequestBuilder
      # @abstract
      class Base
        #: (::Payment) -> void
        def initialize(payment)
          @payment = payment
        end

        # @abstract
        #: -> EspagoClient::Request::Base[untyped, EspagoClient::Response::Charge]
        def build = super

        # @abstract
        #: -> Symbol
        def action = super

        private

        #: -> String
        def positive_url
          Rails.application.routes.url_helpers.success_payment_url(public_id: @payment.public_id)
        end

        #: -> String
        def negative_url
          Rails.application.routes.url_helpers.rejected_payment_url(public_id: @payment.public_id)
        end
      end
    end
  end
end
