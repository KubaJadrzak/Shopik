# typed: strict
# frozen_string_literal: true

module Processor
  module BackRequest
    class Create
      #: (EspagoClient::BackRequest) -> void
      def initialize(back_request)
        @back_request = back_request
      end

      #: -> EspagoClient::Response[EspagoClient::Model::Charge]?
      def process
        charge = @back_request.body
        payment = ::Payment.find_by(public_id: charge.description)
        # An order without a customer keeps no Espago History (ADR 0007).
        return unless payment&.user

        payment.responses.create!(raw_body: @back_request.raw_body)
        payment.update!(espago_charge_id: charge.id) unless payment.espago_charge_id
        # Back requests can arrive late, twice or out of order, so only Espago's current answer counts.
        Charge::Check.new(payment).process
      end
    end
  end
end
