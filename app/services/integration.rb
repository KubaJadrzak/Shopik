# typed: strict
# frozen_string_literal: true

module Integration
  ALL = [
    SecureWebPage.new,
    Iframe3.new,
    Iframe.new,
    GooglePay.new,
    ApplePay.new,
    SavedCard.new,
  ].freeze #: Array[Base]

  class << self
    #: (String param) -> Base?
    def from_param(param) = ALL.find { |integration| integration.selected_by?(param) }

    #: (::Payment) -> Base
    def of(payment)
      ALL.find { |integration| integration.name == payment.integration } #: as !nil
    end
  end
end
