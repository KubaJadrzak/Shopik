# typed: strict
# frozen_string_literal: true

module Processor
  module Refund
    class Create < Base
      # @override
      #: -> void
      def process
        payment = @order_return.payment
        charge_id = payment&.espago_charge_id
        return @order_return.update!(refund_state: 'refused') unless payment&.refundable? && charge_id

        request = EspagoClient::Request::Charge::Refund.new(env: Shopik.espago_env, charge_id:) do |body|
          body.amount = @order_return.amount
          body.external_id = @order_return.public_id
        end
        response = Charge::RequestSender.new(payment).process(request, action: :refund_charge)

        refund = response.body&.last_refund
        if refund
          save_refund(refund)
        else
          @order_return.update!(refund_state: response.request_failed? ? 'refused' : 'unconfirmed')
        end
      end
    end
  end
end
