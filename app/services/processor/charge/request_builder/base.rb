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
        #: -> EspagoClient::Request::Base[untyped, EspagoClient::Model::Charge]
        def build = super

        private

        #: -> String
        def positive_url
          Rails.application.routes.url_helpers.success_payment_url(uuid: @payment.uuid)
        end

        #: -> String
        def negative_url
          Rails.application.routes.url_helpers.rejected_payment_url(uuid: @payment.uuid)
        end
      end
    end
  end
end
