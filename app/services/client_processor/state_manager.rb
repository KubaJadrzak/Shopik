# typed: strict
# frozen_string_literal: true

module ClientProcessor
  class StateManager
    #: (::ClientProcessor::Response) -> void
    def initialize(response)
      @response = response
      @type = response.type #: Symbol?
      @saved_payment_method = response.saved_payment_method #: ::SavedPaymentMethod?
    end

    #: -> void
    def process
      delete_client if @type == :delete
    end

    #: -> void
    def delete_client
      return unless @saved_payment_method && @response.communication_success?

      @saved_payment_method.destroy
    end
  end
end
