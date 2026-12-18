# typed: strict
# frozen_string_literal: true

module Processor
  module Client
    class Delete
      #: (::Card) -> void
      def initialize(card)
        @card = card
      end

      # A client that Espago no longer has is as good as deleted.
      #: -> void
      def process
        response = EspagoClient::Request::Client::Delete.new(
          env:       Shopik.espago_env,
          client_id: @card.espago_client_id,
        ).call.response

        @card.destroy if response.client_deleted? || response.client_not_found?
      end
    end
  end
end
