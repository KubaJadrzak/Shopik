# typed: strict
# frozen_string_literal: true

module PaymentMethod
  # @abstract
  class Base
    include Errors::PaymentErrors

    #: -> String
    def name = self.class.name.to_s.demodulize.underscore

    #: (String param) -> bool
    def selected_by?(param) = param == name

    #: -> Symbol?
    def espago_channel = nil

    #: -> bool
    def direct_charge? = false

    #: -> bool
    def saves_cards? = false

    #: (::Order, ActionController::Parameters) -> String?
    def payment_means(_order, _params) = nil

    # @abstract
    #: (::Payment payment, String? payment_means) -> EspagoClient::Request::Base[untyped, EspagoClient::Response::Charge]
    def charge_request(payment, payment_means) = super

    # @abstract
    #: -> Symbol
    def action = super

    private

    #: (::Payment) -> String
    def positive_url(payment) = Rails.application.routes.url_helpers.success_payment_url(public_id: payment.public_id)

    #: (::Payment) -> String
    def negative_url(payment) = Rails.application.routes.url_helpers.rejected_payment_url(public_id: payment.public_id)
  end
end
