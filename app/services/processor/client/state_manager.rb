# typed: strict
# frozen_string_literal: true

module Processor
  module Client
    class StateManager
      #: (::Card, EspagoClient::Request::Client::Delete::Response) -> void
      def initialize(card, response)
        @card = card
        @response = response
      end

      # A client that Espago no longer has is as good as deleted.
      #: -> void
      def process
        @card.destroy if @response.client_deleted? || @response.client_not_found?
      end
    end
  end
end
