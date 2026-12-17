# typed: strict
# frozen_string_literal: true

module Processor
  module Client
    class StateManager
      #: (::Card, EspagoClient::Response[NilClass]) -> void
      def initialize(card, response)
        @card = card
        @response = response
      end

      #: -> void
      def process
        @card.destroy if @response.success?
      end
    end
  end
end
