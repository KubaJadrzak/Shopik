# typed: strict
# frozen_string_literal: true

module Processor
  module Client
    class Delete
      class ClientNotDeleted < StandardError; end

      #: (String client_id) -> void
      def initialize(client_id)
        @client_id = client_id
      end

      # A client that Espago no longer has is as good as deleted.
      #: -> void
      def process
        response = EspagoClient::Request::Client::Delete.new(env: Shopik.espago_env, client_id: @client_id).call.response
        return if response.client_deleted? || response.client_not_found?

        raise ClientNotDeleted, @client_id
      end
    end
  end
end
