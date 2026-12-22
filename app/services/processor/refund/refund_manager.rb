# typed: strict
# frozen_string_literal: true

module Processor
  module Refund
    class RefundManager
      #: (::Return order_return, EspagoClient::Model::Refund refund) -> void
      def initialize(order_return, refund)
        @order_return = order_return
        @refund = refund
      end

      #: -> void
      def process
        state = @refund.state
        return unless state

        @order_return.update!(state:, espago_refund_id: @refund.id)
      end
    end
  end
end
