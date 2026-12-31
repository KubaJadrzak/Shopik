# typed: strict
# frozen_string_literal: true

module Integration
  class ApplePay < DirectCharge
    # @override
    #: -> String
    def name = 'apple_pay'

    # @override
    #: -> String
    def label = 'Apple Pay'

    # @override
    #: -> Symbol
    def payment_method = :apple_pay

    # Shopik has no Apple Pay merchant account, so Espago's sandbox makes the token the customer's wallet would.
    # @override
    #: (::Order, PaymentForm) -> String
    def payment_means(order, _form)
      EspagoClient::Sandbox::ApplePayToken.new(amount: order.total_price, scenario: :elavon_success).to_s
    rescue EspagoClient::Sandbox::WalletTokenError
      raise PaymentError
    end

    private

    # @override
    #: -> String
    def channel = 'elavon_apple_pay'

    # @override
    #: (EspagoClient::Request::Charge::Create::Body body, String? payment_means) -> void
    def pay_with(body, payment_means)
      body.apple_pay = payment_means
    end
  end
end
