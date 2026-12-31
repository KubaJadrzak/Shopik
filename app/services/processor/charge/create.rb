# typed: strict
# frozen_string_literal: true

module Processor
  module Charge
    class Create < Base
      #: (::Payment payment, payment_means: String?) -> void
      def initialize(payment, payment_means:)
        super(payment)
        @payment_means = payment_means
        @payment_method = PaymentMethod.of(payment) #: PaymentMethod::Base
      end

      # @override
      #: -> EspagoClient::Response[EspagoClient::Model::Charge]
      def process
        request = @payment_method.charge_request(@payment, @payment_means)
        response = send_request(request, action: @payment_method.action)
        @payment.update!(state: state_without_charge(response)) unless response.request_succeeded?

        response
      end

      private

      # An unanswered direct charge may have gone through, but nobody can pay on a page whose address never arrived.
      #: (EspagoClient::Response[EspagoClient::Model::Charge]) -> String
      def state_without_charge(response)
        response.request_uncertain? && @payment_method.direct_charge? ? 'unconfirmed' : 'refused'
      end
    end
  end
end
