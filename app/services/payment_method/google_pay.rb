# typed: strict
# frozen_string_literal: true

module PaymentMethod
  class GooglePay < DirectCharge
    # @override
    #: -> Symbol
    def espago_channel = :elavon_google_pay

    # Shopik has no Google Pay merchant account, so Espago's sandbox makes the token the customer's wallet would.
    # @override
    #: (::Order, ActionController::Parameters) -> String
    def payment_means(_order, _params)
      EspagoClient::Sandbox::GooglePayToken.new(env: Shopik.espago_env, scenario: :elavon_pan_only).to_s
    rescue EspagoClient::Sandbox::WalletTokenError
      raise payment_error!
    end

    private

    # @override
    #: (EspagoClient::Request::Charge::Create::Body body, String? payment_means) -> void
    def pay_with(body, payment_means)
      body.google_pay = payment_means
    end
  end
end
