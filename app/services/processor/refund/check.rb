# typed: strict
# frozen_string_literal: true

module Processor
  module Refund
    class Check < Base
      # @override
      #: -> void
      def process
        payment = @order_return.payment
        charge_id = payment&.espago_charge_id
        return unless payment && charge_id && @order_return.refund_unfinished?

        request = EspagoClient::Request::Refund::GetByExternalId.new(
          env:         Shopik.espago_env,
          charge_id:,
          external_id: @order_return.public_id,
        )
        response = Charge::RequestSender.new(payment).process(request, action: :find_refund)
        refund = response.body

        if refund
          save_refund(refund)
        elsif response.refund_not_found? && @order_return.created_at <= Charge::Check::LOOKUP_PERIOD.ago
          @order_return.update!(refund_state: 'refused')
        end
      end
    end
  end
end
