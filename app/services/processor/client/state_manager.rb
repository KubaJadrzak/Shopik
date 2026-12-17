# typed: strict
# frozen_string_literal: true

module Processor
  module Client
    class StateManager
      #: (::SavedPaymentMethod, EspagoClient::Response[NilClass]) -> void
      def initialize(saved_payment_method, response)
        @saved_payment_method = saved_payment_method
        @response = response
      end

      #: -> void
      def process
        @saved_payment_method.destroy if @response.success?
      end
    end
  end
end
