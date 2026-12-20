# typed: strict
# frozen_string_literal: true

module PaymentMethod
  class SavedCard < DirectCharge
    # @override
    #: (String param) -> bool
    def selected_by?(param) = param.start_with?('card_')

    # @override
    #: -> Symbol
    def espago_channel = :elavon_cc

    # @override
    #: (::Order, ActionController::Parameters) -> String
    def payment_means(order, params)
      user = order.user #: as !nil
      card = user.cards.find_by(public_id: params[:payment_method]) #: ::Card?
      raise payment_error! unless card
      raise payment_error!('This card has expired!') if card.expired?

      card.espago_client_id
    end

    private

    # @override
    #: (EspagoClient::Request::Charge::Create::Body body, String? payment_means) -> void
    def pay_with(body, payment_means)
      body.client = payment_means
    end
  end
end
