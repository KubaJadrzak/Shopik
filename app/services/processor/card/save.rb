# typed: strict
# frozen_string_literal: true

module Processor
  module Card
    class Save
      #: (::Payment payment, EspagoClient::Model::Charge charge) -> void
      def initialize(payment, charge)
        @payment = payment
        @client = charge.client #: String?
        @details = charge.card #: EspagoClient::Model::Card?
      end

      # The customer has already paid, so a card that can't be saved must not undo the payment.
      #: -> void
      def process
        client = @client
        return unless client

        ::Card.transaction(requires_new: true) { @payment.update!(card: store_card(client)) }
      rescue ActiveRecord::ActiveRecordError => e
        Rails.error.report(e)
        DeleteEspagoClientJob.perform_later(client) if client
      end

      private

      # Espago gives a card a new client each time it is saved, so its Saved Card moves to the new client and the old one goes.
      #: (String client) -> ::Card
      def store_card(client)
        user = @payment.user #: as !nil
        card = find_card(user) || user.cards.new
        old_client = card.espago_client_id if card.persisted?

        card.update!(
          espago_client_id: client,
          card_identifier:  @details&.card_identifier,
          company:          @details&.company,
          last4:            @details&.last4,
          first_name:       @details&.first_name,
          last_name:        @details&.last_name,
          month:            @details&.month,
          year:             @details&.year,
        )
        DeleteEspagoClientJob.perform_later(old_client) if old_client && old_client != client
        card
      end

      #: (::User user) -> ::Card?
      def find_card(user)
        card_identifier = @details&.card_identifier
        user.cards.find_by(card_identifier:) if card_identifier
      end
    end
  end
end
