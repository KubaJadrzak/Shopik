# typed: strict
# frozen_string_literal: true

module Processor
  module Cancellation
    class Create
      #: (::Order) -> void
      def initialize(order)
        @order = order
      end

      # Returns :cancelled, or why the order isn't: :shipped, :in_progress, :rejected or :uncertain.
      #: -> Symbol
      def process
        @order.payments.select(&:unfinished?).each { |payment| Charge::Discard.new(payment).process }
        payment = @order.executed_payment

        if payment
          reverse(payment)
        elsif @order.payments.any?(&:unfinished?)
          :in_progress
        else
          @order.update!(cancelled_at: Time.current)
          :cancelled
        end
      end

      private

      # Espago settles, and so ships the order, on its own schedule, so Shopik asks for the charge before reversing it.
      #: (::Payment) -> Symbol
      def reverse(payment)
        Charge::Check.new(payment).process
        return outcome(payment) if payment.reversed? || payment.settled?

        response = Charge::Reverse.new(payment).process
        Charge::Check.new(payment).process unless payment.reversed?
        outcome(payment, response)
      end

      #: (::Payment, ?EspagoClient::Response[EspagoClient::Model::Charge]?) -> Symbol
      def outcome(payment, response = nil)
        if payment.reversed? then :cancelled
        elsif payment.settled? then :shipped
        elsif response&.request_uncertain? then :uncertain
        else :rejected
        end
      end
    end
  end
end
