# typed: strict
# frozen_string_literal: true

module Integration
  # @abstract
  class Base
    include Errors::PaymentErrors

    # @abstract
    #: -> String
    def name = super

    # @abstract
    #: -> String
    def label = super

    # @abstract
    #: -> Symbol
    def action = super

    # @abstract
    #: (::Payment payment, String? payment_means) -> EspagoClient::Request::Base[untyped, EspagoClient::Response::Charge]
    def charge_request(payment, payment_means) = super

    # @abstract
    #: -> Symbol?
    def payment_method = super

    # @abstract
    #: (::Order, PaymentForm) -> String?
    def payment_means(order, form) = super

    #: (String param) -> bool
    def selected_by?(param) = param == name

    #: -> bool
    def direct_charge? = false

    #: -> bool
    def saves_cards? = false

    #: (::Order, PaymentForm) -> ::Card?
    def saved_card(_order, _form) = nil

    private

    #: (::Payment) -> String
    def positive_url(payment) = Rails.application.routes.url_helpers.success_payment_url(public_id: payment.public_id)

    #: (::Payment) -> String
    def negative_url(payment) = Rails.application.routes.url_helpers.rejected_payment_url(public_id: payment.public_id)
  end
end
