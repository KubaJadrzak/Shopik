# typed: strict
# frozen_string_literal: true

module Processor
  module BackRequest
    class Create
      #: (EspagoClient::BackRequest) -> void
      def initialize(back_request)
        @back_request = back_request
      end

      #: -> void
      def process
        payment = ::Payment.find_by(public_id: @back_request.body.description)
        return unless payment

        payment.responses.create!(raw_body: @back_request.raw_body)
        Charge::StateManager.new(payment, @back_request).process
      end
    end
  end
end
