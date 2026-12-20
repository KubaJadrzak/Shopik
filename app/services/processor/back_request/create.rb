# typed: strict
# frozen_string_literal: true

module Processor
  module BackRequest
    # Takes a back request as a signal to ask Espago for the charge, since back requests can arrive late, twice or out of order.
    class Create
      #: (EspagoClient::BackRequest) -> void
      def initialize(back_request)
        @back_request = back_request
      end

      # Returns Espago's answer to the check, or nil when the charge isn't one of Shopik's payments.
      #: -> EspagoClient::Response[EspagoClient::Model::Charge]?
      def process
        charge = @back_request.body
        payment = ::Payment.find_by(public_id: charge.description)
        return unless payment

        payment.responses.create!(raw_body: @back_request.raw_body)
        payment.update!(espago_charge_id: charge.id) unless payment.espago_charge_id
        Charge::Check.new(payment).process
      end
    end
  end
end
