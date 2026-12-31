# typed: strict
# frozen_string_literal: true

module Integration
  class SavedCard < DirectCharge
    # @override
    #: -> String
    def name = 'saved_card'

    # @override
    #: -> String
    def label = 'Saved Card'

    # @override
    #: -> Symbol
    def payment_method = :saved_card

    # @override
    #: (String param) -> bool
    def selected_by?(param) = param.start_with?('card_')

    # @override
    #: (::Order, PaymentForm) -> ::Card
    def saved_card(order, form)
      user = order.user #: as !nil
      card = user.cards.find_by(public_id: form.integration) #: ::Card?
      raise PaymentError unless card
      raise PaymentError, 'This card has expired!' if card.expired?

      card
    end

    # @override
    #: (::Order, PaymentForm) -> String
    def payment_means(order, form) = saved_card(order, form).espago_client_id

    private

    # @override
    #: -> String
    def channel = 'elavon_cc'

    # @override
    #: (EspagoClient::Request::Charge::Create::Body body, String? payment_means) -> void
    def pay_with(body, payment_means)
      body.client = payment_means
    end
  end
end
