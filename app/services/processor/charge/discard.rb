# typed: strict
# frozen_string_literal: true

module Processor
  module Charge
    # Ends an unfinished charge at Espago, so that the customer can start another payment without paying twice.
    class Discard
      #: (::Payment) -> void
      def initialize(payment)
        @payment = payment
      end

      #: -> void
      def process
        Check.new(@payment).process unless @payment.espago_charge_id

        charge_id = @payment.espago_charge_id
        return unless charge_id && @payment.unfinished?

        request = EspagoClient::Request::Charge::Discard.new(env: Shopik.espago_env, charge_id:)
        response = RequestSender.new(@payment).process(request, action: :discard_charge)
        RequestManager.new(@payment, response, charge_details: false).process

        Check.new(@payment).process unless response.request_succeeded?
      end
    end
  end
end
