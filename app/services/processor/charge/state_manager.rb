# typed: strict
# frozen_string_literal: true

module Processor
  module Charge
    # Writes what Espago said about a charge onto the payment, its order and the user's cards.
    class StateManager
      # Takes either an EspagoClient response or a back request: both carry the charge as body and Espago's JSON as raw_body.
      # Refunds and reversals pass charge_details: false, because their charge carries the refund's transaction id.
      #: (::Payment payment, (EspagoClient::Response[EspagoClient::Model::Charge] | EspagoClient::BackRequest) source, ?charge_details: bool) -> void
      def initialize(payment, source, charge_details: true)
        @payment = payment
        @order = payment.order #: ::Order?
        @charge = source.body #: EspagoClient::Model::Charge?
        @raw_body = source.raw_body #: String?
        @state = state_of(source) #: String?
        @charge_details = charge_details
      end

      #: -> void
      def process
        return unless @order

        attach_client
        update_order

        @payment.state = @state if @state
        @payment.response = @raw_body if @raw_body

        if @charge_details
          update_charge_details
          create_client
        end

        @payment.save(validate: false)
      end

      private

      # Espago's charge state, or the response's http_error when there is none: client_error for a 4xx, otherwise one of UNCERTAIN_STATUSES.
      #: ((EspagoClient::Response[EspagoClient::Model::Charge] | EspagoClient::BackRequest) source) -> String?
      def state_of(source)
        return source.body.state if source.is_a?(EspagoClient::BackRequest)

        source.http_error&.to_s || source.body&.state
      end

      #: -> bool
      def success?
        SUCCESS_STATUSES.include?(@charge&.state)
      end

      #: -> void
      def update_charge_details
        charge = @charge
        return unless charge

        @payment.assign_attributes(
          reject_reason:        charge.reject_reason,
          issuer_response_code: charge.issuer_response_code,
          behaviour:            charge.behaviour,
          **{
            espago_payment_id:    charge.id,
            espago_client_id:     charge.client,
            card_identifier:      charge.card&.card_identifier,
            transaction_id:       charge.transaction_id,
            espago_payment_token: charge.payment_token,
          }.compact,
        )
      end

      #: -> void
      def attach_client
        return unless @payment.card.nil? && success?

        card = find_card
        @payment.card = card if card
      end

      #: -> void
      def update_order
        return unless @order

        @order.state = ORDER_STATUS_MAP.fetch(@state.to_s, 'Payment Error')
        @order.save(validate: false)
      end

      #: -> void
      def create_client
        charge = @charge
        espago_client_id = charge&.client
        return unless charge && espago_client_id && @payment.storing? && success? && find_card.nil?

        card = charge.card
        @payment.user.cards.create(
          state:            'CIT Verified',
          espago_client_id:,
          card_identifier:  card&.card_identifier,
          company:          card&.company,
          last4:            card&.last4,
          first_name:       card&.first_name,
          last_name:        card&.last_name,
          month:            card&.month,
          year:             card&.year,
        )

        attach_client
      end

      #: -> ::Card?
      def find_card
        espago_client_id = @charge&.client
        return unless espago_client_id

        ::Card.find_by(espago_client_id:)
      end
    end
  end
end
