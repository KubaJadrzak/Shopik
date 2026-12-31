# typed: strict
# frozen_string_literal: true

module Integration
  class GooglePay < DirectCharge
    # @override
    #: -> String
    def name = 'google_pay'

    # @override
    #: -> String
    def label = 'Google Pay'

    # @override
    #: -> Symbol
    def payment_method = :google_pay

    # Shopik has no Google Pay merchant account, so Espago's sandbox makes the token the customer's wallet would.
    # @override
    #: (::Order, PaymentForm) -> String
    def payment_means(_order, _form)
      EspagoClient::Sandbox::GooglePayToken.new(env: Shopik.espago_env, scenario: :elavon_pan_only).to_s
    rescue EspagoClient::Sandbox::WalletTokenError
      raise PaymentError
    end

    private

    # @override
    #: -> String
    def channel = 'elavon_google_pay'

    # @override
    #: (EspagoClient::Request::Charge::Create::Body body, String? payment_means) -> void
    def pay_with(body, payment_means)
      body.google_pay = payment_means
    end
  end
end
