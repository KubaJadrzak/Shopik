# typed: strict
# frozen_string_literal: true

module Processor
  module Charge
    # Writes what Espago said about a charge onto the payment and the user's cards. An answer without a charge changes nothing.
    class RequestManager
      # Refunds and reversals pass charge_details: false, because their charge carries the refund's transaction id.
      #: (::Payment payment, EspagoClient::Response[EspagoClient::Model::Charge] response, ?charge_details: bool) -> void
      def initialize(payment, response, charge_details: true)
        @payment = payment
        @charge = response.body #: EspagoClient::Model::Charge?
        @charge_details = charge_details
      end

      #: -> void
      def process
        charge = @charge
        state = charge&.state
        return unless charge && state

        @payment.state = state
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
        assign_settled_at(charge) if @payment.executed?
      end

      # Espago sends reversable: true with an executed charge until it settles it, and then leaves the field out.
      #: (EspagoClient::Model::Charge) -> void
      def assign_settled_at(charge)
        @payment.settled_at = charge.reversable ? nil : @payment.settled_at || Time.current
      end

      # The payment is already saved, so a card that can't be saved must not undo it.
      #: (EspagoClient::Model::Charge) -> void
      def save_card(charge)
        card = find_card(charge) || create_card(charge)
        @payment.update!(card:) if card
      rescue ActiveRecord::ActiveRecordError => e
        Rails.error.report(e)
      end

      #: (EspagoClient::Model::Charge) -> ::Card?
      def find_card(charge)
        ::Card.find_by(espago_client_id: charge.client) if charge.client
      end

      #: (EspagoClient::Model::Charge) -> ::Card?
      def create_card(charge)
        return unless charge.client && @payment.storing?

        card = charge.card
        @payment.user.cards.create!(
          espago_client_id: charge.client,
          card_identifier:  card&.card_identifier,
          company:          card&.company,
          last4:            card&.last4,
          first_name:       card&.first_name,
          last_name:        card&.last_name,
          month:            card&.month,
          year:             card&.year,
        )
      end
    end
  end
end
