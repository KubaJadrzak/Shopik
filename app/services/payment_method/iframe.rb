# typed: strict
# frozen_string_literal: true

module PaymentMethod
  class Iframe < DirectCharge
    # @override
    #: -> Symbol
    def espago_channel = :elavon_cc

    # @override
    #: -> bool
    def saves_cards? = true

    # @override
    #: (::Order, ActionController::Parameters) -> String?
    def payment_means(_order, params) = params[:card_token]

    private

    # @override
    #: (EspagoClient::Request::Charge::Create::Body body, String? payment_means) -> void
    def pay_with(body, payment_means)
      body.card = payment_means
    end
  end
end
