# typed: strict
# frozen_string_literal: true

module Processor
  module Charge
    class RequestManager
      ESPAGO_PAYMENT_METHODS = { 'cc' => :card, 'google_pay' => :google_pay, 'apple_pay' => :apple_pay }.freeze #: Hash[String, Symbol]

      #: (::Payment payment, EspagoClient::Response[EspagoClient::Model::Charge] response) -> void
      def initialize(payment, response)
        @payment = payment
        @raw_body = response.raw_body #: String?
        @charge = response.body #: EspagoClient::Model::Charge?
      end

      # Takes a lock, because a returning customer, a job and a back request can all check one payment at the same moment.
      #: -> void
      def process
        charge = @charge
        return if charge.nil? || charge.state.nil?

        @payment.with_lock { save_charge(charge) unless outdated?(charge) }
      end

      private

      # Answers can overtake each other, but at Espago a successful charge can only be refunded or reversed, and a reversed one stays reversed.
      #: (EspagoClient::Model::Charge) -> bool
      def outdated?(charge)
        @payment.reversed? || (@payment.executed? && ::Payment.outcome_of(charge.state) != :success)
      end

      #: (EspagoClient::Model::Charge) -> void
      def save_charge(charge)
        assign_charge(charge)
        # Espago sends reversable: true with an executed charge until it settles it, and then leaves the field out.
        @payment.settled_at ||= Time.current if @payment.executed? && !charge.reversable
        @payment.save!
        Card::Save.new(@payment, charge).process if @payment.storing? && @payment.saved_change_to_state?(to: 'executed')
      end

      #: (EspagoClient::Model::Charge) -> void
      def assign_charge(charge)
        @payment.assign_attributes(
          # What was refunded belongs to the order's returns (ADR 0002).
          state:                charge.refunded? ? 'executed' : charge.state,
          reject_reason:        charge.reject_reason,
          issuer_response_code: charge.issuer_response_code,
          behaviour:            charge.behaviour,
          **{
            espago_charge_id:     charge.id,
            espago_client_id:     charge.client,
            card_identifier:      charge.card&.card_identifier,
            espago_payment_token: charge.payment_token,
            # A refunded charge carries the transaction of its refund instead of its own.
            transaction_id:       (charge.transaction_id unless charge.refunded?),
            payment_method:       Integration.of(@payment).payment_method || reported_payment_method(charge),
          }.compact,
        )
      end

      # Read from Espago's raw answer, because the gem's charge leaves it out. Until there is a transaction, it is `cc`, whatever the customer will pick.
      #: (EspagoClient::Model::Charge) -> Symbol?
      def reported_payment_method(charge)
        ESPAGO_PAYMENT_METHODS[JSON.parse(@raw_body.to_s)['payment_method']] if charge.transaction_id
      end
    end
  end
end
