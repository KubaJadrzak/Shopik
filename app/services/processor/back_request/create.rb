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
        subject = find_subject

        return unless subject

        case subject
        when ::Payment
          subject.responses.create!(raw_body: @back_request.raw_body)
          Charge::StateManager.new(subject, @back_request).process
        when ::Card
        end
      end

      #: -> (::Payment | ::Card)?
      def find_subject
        public_id = @back_request.body.description

        return unless public_id.present?

        if public_id.starts_with?('pay')
          ::Payment.find_by(public_id:)
        elsif public_id.starts_with?('card')
          ::Card.find_by(public_id:)
        end
      end
    end
  end
end
