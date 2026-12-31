# typed: strict
# frozen_string_literal: true

module Processor
  module Charge
    class RequestManager
      # What Espago calls the payment methods it offers on its page.
      PAYMENT_METHODS = { 'cc' => :card, 'google_pay' => :google_pay, 'apple_pay' => :apple_pay }.freeze #: Hash[String, Symbol]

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
        state = charge&.state
        return unless charge && state

        @payment.with_lock { save_charge(charge, state) unless outdated?(state) }
      end

      private

      # Answers can overtake each other, but at Espago a successful charge never becomes unfinished again, and a reversed one stays reversed.
      #: (String state) -> bool
      def outdated?(state)
        @payment.reversed? || (@payment.executed? && ::Payment.outcome_of(state) == :unfinished)
      end

      #: (EspagoClient::Model::Charge charge, String state) -> void
      def save_charge(charge, state)
        # What was refunded belongs to the order's returns (ADR 0002), and a refunded charge carries its refund's transaction.
        if state == 'refunded'
          @payment.state = 'executed'
        else
          @payment.state = state
          assign_charge_details(charge)
        end
        # Espago sends reversable: true with an executed charge until it settles it, and then leaves the field out.
        @payment.settled_at ||= Time.current if @payment.executed? && !charge.reversable
        @payment.save!
        save_card(charge) if @payment.saved_change_to_state?(to: 'executed')
      end

      #: (EspagoClient::Model::Charge) -> void
      def assign_charge_details(charge)
        @payment.assign_attributes(
          reject_reason:        charge.reject_reason,
          issuer_response_code: charge.issuer_response_code,
          behaviour:            charge.behaviour,
          **{
            espago_charge_id:     charge.id,
            espago_client_id:     charge.client,
            card_identifier:      charge.card&.card_identifier,
            transaction_id:       charge.transaction_id,
            espago_payment_token: charge.payment_token,
          }.compact,
        )
        assign_payment_method if charge.transaction_id && !@payment.direct_charge?
      end

      # Read from Espago's raw answer, because the gem's charge leaves it out. Until there is a transaction, Espago says `cc` whatever the customer will pick.
      #: -> void
      def assign_payment_method
        payment_method = PAYMENT_METHODS[JSON.parse(@raw_body.to_s)['payment_method']]
        @payment.payment_method = payment_method if payment_method
      end

      #: (EspagoClient::Model::Charge) -> void
      def save_card(charge)
        if @payment.storing?
          Card::Save.new(@payment, charge).process
        elsif @payment.saved_card?
          @payment.update!(card: @payment.user.cards.find_by(espago_client_id: charge.client))
        end
      end
    end
  end
end
