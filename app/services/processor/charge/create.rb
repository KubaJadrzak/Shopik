# typed: strict
# frozen_string_literal: true

module Processor
  module Charge
    class Create
      #: (::Payment payment, payment_means: String?) -> void
      def initialize(payment, payment_means:)
        @payment = payment
        @payment_means = payment_means
        @payment_method = PaymentMethod.of(payment) #: PaymentMethod::Base
      end

      #: -> EspagoClient::Response[EspagoClient::Model::Charge]
      def process
        request = @payment_method.charge_request(@payment, @payment_means)
        response = RequestSender.new(@payment).process(request, action: @payment_method.action)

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
        response.request_uncertain? && @payment_method.direct_charge? ? 'unconfirmed' : 'refused'
      end
    end
  end
end
