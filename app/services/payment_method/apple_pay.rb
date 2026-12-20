# typed: strict
# frozen_string_literal: true

module PaymentMethod
  class ApplePay < DirectCharge
    # @override
    #: -> Symbol
    def espago_channel = :elavon_apple_pay

    # Shopik has no Apple Pay merchant account, so Espago's sandbox makes the token the customer's wallet would.
    # @override
    #: (::Order, ActionController::Parameters) -> String
    def payment_means(order, _params)
      EspagoClient::Sandbox::ApplePayToken.new(amount: order.total_price, scenario: :elavon_success).to_s
    rescue EspagoClient::Sandbox::WalletTokenError
      raise payment_error!
    end

    private

    # @override
    #: (EspagoClient::Request::Charge::Create::Body body, String? payment_means) -> void
    def pay_with(body, payment_means)
      body.apple_pay = payment_means
    end
  end
end
