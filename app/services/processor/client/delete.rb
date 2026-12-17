# typed: strict
# frozen_string_literal: true

module Processor
  module Client
    class Delete
      #: (::SavedPaymentMethod) -> void
      def initialize(saved_payment_method)
        @saved_payment_method = saved_payment_method
      end

      #: -> EspagoClient::Response[NilClass]
      def process
        response = EspagoClient::Request::DeleteClient.new(
          env:       Shopik.espago_env,
          client_id: @saved_payment_method.espago_client_id,
        ).call

        StateManager.new(@saved_payment_method, response).process

        response
      end
    end
  end
end
