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

        if response.request_succeeded?
          RequestManager.new(@payment, response).process
        else
          @payment.update!(state: state_without_charge(response))
        end

        response
      end

      private

      # A direct charge may have gone through without Shopik hearing of it.
      # Nobody can pay on a page whose address the customer never received.
      #: (EspagoClient::Response[EspagoClient::Model::Charge]) -> String
      def state_without_charge(response)
        response.request_uncertain? && @payment.direct_charge? ? 'unconfirmed' : 'refused'
      end

      #: -> RequestBuilder::Base
      def request_builder
        if @payment.direct_charge?
          RequestBuilder::CreateCharge.new(@payment)
        elsif @payment.iframe3?
          RequestBuilder::InitCharge.new(@payment)
        else
          RequestBuilder::RegisterSecureWebPage.new(@payment)
        end
      end
    end
  end
end
