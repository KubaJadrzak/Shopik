# typed: strict
# frozen_string_literal: true

module PaymentMethod
  ALL = [
    SecureWebPage.new,
    Iframe.new,
    Iframe3.new,
    GooglePay.new,
    ApplePay.new,
    SavedCard.new,
  ].freeze #: Array[Base]

  class << self
    #: (String param) -> Base?
    def from_param(param) = ALL.find { |payment_method| payment_method.selected_by?(param) }

    #: (::Payment) -> Base
    def of(payment)
      ALL.find { |payment_method| payment_method.name == payment.payment_method } #: as !nil
    end
  end
end
