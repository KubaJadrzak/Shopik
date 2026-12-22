# typed: strict
# frozen_string_literal: true

module Processor
  module Refund
    # Finds the refund of a return whose request Espago didn't answer.
    class Check
      #: (::Return order_return) -> void
      def initialize(order_return)
        @order_return = order_return
      end

      #: -> void
      def process
        payment = @order_return.payment
        charge_id = payment&.espago_charge_id
        return unless payment && charge_id && @order_return.unfinished?

        request = EspagoClient::Request::Refund::GetByExternalId.new(
          env:         Shopik.espago_env,
          charge_id:,
          external_id: @order_return.public_id,
        )
        response = Charge::RequestSender.new(payment).process(request, action: :find_refund)
        refund = response.body

        if refund
          RefundManager.new(@order_return, refund).process
        elsif response.refund_not_found? && @order_return.created_at <= Charge::Check::LOOKUP_PERIOD.ago
          @order_return.update!(state: 'refused')
        end
      end
    end
  end
end
