# typed: strict
# frozen_string_literal: true

module Processor
  module Card
    class Delete
      #: (::Card card) -> void
      def initialize(card)
        @card = card
      end

      # The client goes first, because only the card still knows which client to delete when Espago does not answer.
      #: -> bool
      def process
        Client::Delete.new(@card.espago_client_id).process
        @card.destroy!
        true
      rescue Client::Delete::ClientNotDeleted
        false
      end
    end
  end
end
