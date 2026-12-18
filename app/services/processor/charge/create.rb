# typed: strict
# frozen_string_literal: true

module Processor
  module Charge
    class Create
      #: (payment: ::Payment) -> void
      def initialize(payment:)
        @payment = payment
      end

      #: -> EspagoClient::Response[EspagoClient::Model::Charge]
      def process
        builder = request_builder
        response = RequestSender.new(@payment, builder.build, action: builder.action).process

        StateManager.new(@payment, response).process

        response
      end

      private

      #: -> RequestBuilder::Base
      def request_builder
        case @payment.payment_method
        when 'iframe', 'cit', 'google_pay', 'apple_pay'
          RequestBuilder::CreateCharge.new(@payment)
        when 'iframe3'
          RequestBuilder::InitCharge.new(@payment)
        else
          RequestBuilder::RegisterSecureWebPage.new(@payment)
        end
      end
    end
  end
end
