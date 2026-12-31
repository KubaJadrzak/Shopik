# typed: strict
# frozen_string_literal: true

module Processor
  module Charge
    class RequestManager
      # What Espago calls the payment methods it offers on its page.
      PAYMENT_METHODS = { 'cc' => :card, 'google_pay' => :google_pay, 'apple_pay' => :apple_pay }.freeze #: Hash[String, Symbol]

      # Refunds and reversals pass charge_details: false, because their charge carries the refund's transaction id.
      #: (::Payment payment, EspagoClient::Response[EspagoClient::Model::Charge] response, ?charge_details: bool) -> void
      def initialize(payment, response, charge_details: true)
        @payment = payment
        @raw_body = response.raw_body #: String?
        @charge = response.body #: EspagoClient::Model::Charge?
        @charge_details = charge_details
      end

      #: -> void
      def process
        charge = @charge
        state = charge&.state
        return unless charge && state

        # What was refunded belongs to the order's returns, so a refunded charge leaves its payment executed (ADR 0002).
        @payment.state = state unless state == 'refunded'
        assign_charge_details(charge) if @charge_details
        @payment.save!

        save_card(charge) if @payment.executed? && @payment.card.nil?
      end

      private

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
        assign_payment_method unless @payment.direct_charge?
        assign_settled_at(charge) if @payment.executed?
      end

      # The gem's charge leaves out the payment method, so it comes from Espago's answer itself.
      #: -> void
      def assign_payment_method
        payment_method = PAYMENT_METHODS[JSON.parse(@raw_body.to_s)['payment_method']]
        @payment.payment_method = payment_method if payment_method
      end

      # Espago sends reversable: true with an executed charge until it settles it, and then leaves the field out.
      #: (EspagoClient::Model::Charge) -> void
      def assign_settled_at(charge)
        @payment.settled_at = charge.reversable ? nil : @payment.settled_at || Time.current
      end

      # The payment is already saved, so a card that can't be saved must not undo it.
      #: (EspagoClient::Model::Charge) -> void
      def save_card(charge)
        client = charge.client
        return unless client

        card = @payment.storing? ? store_card(client, charge.card) : @payment.user.cards.find_by(espago_client_id: client)
        @payment.update!(card:) if card
      rescue ActiveRecord::ActiveRecordError => e
        Rails.error.report(e)
      end

      # Espago gives a card a new client each time it is saved, so its Saved Card moves to the new client and the old one goes.
      #: (String client, EspagoClient::Model::Card? details) -> ::Card
      def store_card(client, details)
        card_identifier = details&.card_identifier
        card = (@payment.user.cards.find_by(card_identifier:) if card_identifier) || @payment.user.cards.new
        old_client = card.espago_client_id if card.persisted?

        card.update!(
          espago_client_id: client,
          card_identifier:,
          company:          details&.company,
          last4:            details&.last4,
          first_name:       details&.first_name,
          last_name:        details&.last_name,
          month:            details&.month,
          year:             details&.year,
        )
        DeleteEspagoClientJob.perform_later(old_client) if old_client && old_client != client
        card
      end
    end
  end
end
