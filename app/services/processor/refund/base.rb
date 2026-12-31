# typed: strict
# frozen_string_literal: true

module Processor
  module Refund
    # @abstract
    class Base
      #: (::Return order_return) -> void
      def initialize(order_return)
        @order_return = order_return
      end

      # @abstract
      #: -> void
      def process = super

      private

      #: (EspagoClient::Model::Refund refund) -> void
      def save_refund(refund)
        state = refund.state
        @order_return.update!(refund_state: state, espago_refund_id: refund.id) if state
      end

      # For answers without a refund. Takes a lock, because the job may have found the refund in the meantime.
      #: (String state) -> void
      def save_state_without_refund(state)
        @order_return.with_lock { @order_return.update!(refund_state: state) unless @order_return.espago_refund_id }
      end
    end
  end
end
