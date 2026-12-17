# typed: strict
# frozen_string_literal: true

module PaymentProcessor
  class Charge
    #: (payment: ::Payment, ?payment_means: (String | Hash[Symbol, untyped])?) -> void
    def initialize(payment:, payment_means: nil)
      @payment = payment
      @payment_means = payment_means
    end

    #: -> EspagoClient::Response[EspagoClient::Model::Charge]
    def process
      response = build_request.call

      StateManager.new(@payment, response).process

      response
    end

    private

    #: -> (EspagoClient::Request::CreateCharge | EspagoClient::Request::InitCharge | EspagoClient::Request::RegisterSecureWebPage)
    def build_request
      case @payment.payment_method
      when 'iframe'
        create_charge do |b|
          b.card = token
          b.cof = @payment.cof
        end
      when 'cit'
        create_charge do |b|
          b.client = token
          b.cof = @payment.cof
        end
      when 'google_pay'
        create_charge do |b|
          b.channel = 'elavon_google_pay'
          b.google_pay = wallet_payload
        end
      when 'apple_pay'
        create_charge do |b|
          b.channel = 'elavon_apple_pay'
          b.apple_pay = wallet_payload
        end
      when 'iframe3'
        init_charge
      else
        register_secure_web_page
      end
    end

    #: { (EspagoClient::Request::CreateCharge::Body) -> void } -> EspagoClient::Request::CreateCharge
    def create_charge(&)
      EspagoClient::Request::CreateCharge.new(env: Shopik.espago_env) do |b|
        b.amount = @payment.amount
        b.currency = @payment.currency
        b.description = @payment.uuid
        b.positive_url = positive_url
        b.negative_url = negative_url
        yield b
      end
    end

    #: -> EspagoClient::Request::InitCharge
    def init_charge
      EspagoClient::Request::InitCharge.new(env: Shopik.espago_env) do |b|
        b.amount = @payment.amount
        b.currency = @payment.currency
        b.description = @payment.uuid
        b.cof = @payment.cof
      end
    end

    #: -> EspagoClient::Request::RegisterSecureWebPage
    def register_secure_web_page
      EspagoClient::Request::RegisterSecureWebPage.new(env: Shopik.espago_env) do |b|
        b.amount = @payment.amount
        b.currency = @payment.currency
        b.kind = @payment.kind
        b.title = @payment.uuid
        b.description = @payment.uuid
        b.positive_url = positive_url
        b.negative_url = negative_url
        b.cof = @payment.cof
      end
    end

    # The card token (cc_…) for iframe, or the Espago client id (cli_…) for cit.
    #: -> String?
    def token
      means = @payment_means
      means if means.is_a?(String)
    end

    # The Google Pay or Apple Pay payload, forwarded to Espago as it is.
    #: -> Hash[Symbol, untyped]?
    def wallet_payload
      means = @payment_means
      means if means.is_a?(Hash)
    end

    #: -> String
    def positive_url
      Rails.application.routes.url_helpers.success_payment_url(uuid: @payment.uuid)
    end

    #: -> String
    def negative_url
      Rails.application.routes.url_helpers.rejected_payment_url(uuid: @payment.uuid)
    end
  end
end
