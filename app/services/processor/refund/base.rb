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
    end
  end
end
