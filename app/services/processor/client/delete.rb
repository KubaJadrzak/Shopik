# typed: strict
# frozen_string_literal: true

module Processor
  module Client
    class Delete
      #: (::Card) -> void
      def initialize(card)
        @card = card
      end

      #: -> EspagoClient::Request::Client::Delete::Response
      def process
        response = EspagoClient::Request::Client::Delete.new(
          env:       Shopik.espago_env,
          client_id: @card.espago_client_id,
        ).call.response

        StateManager.new(@card, response).process

        response
      end
    end
  end
end
