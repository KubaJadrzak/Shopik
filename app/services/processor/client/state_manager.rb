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

      #: -> void
      def process
        @card.destroy if @response.client_deleted?
      end
    end
  end
end
