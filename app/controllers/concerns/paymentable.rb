# typed: strict
# frozen_string_literal: true

# @requires_ancestor: ApplicationController
module Paymentable
  include Errors::PaymentErrors

  private

  #: -> void
  def set_payment
    @payment = Payment.find_by(uuid: params[:uuid]) #: ::Payment?
  end

  #: -> void
  def set_order
    order_number = params[:order_number]
    raise payment_error! unless order_number.present?

    @order = Order.includes(order_items: :product).find_by(uuid: order_number) #: ::Order?
  end

  #: -> void
  def set_saved_payment_methods
    @saved_payment_methods = current_user.saved_payment_methods #: ::ActiveRecord::Relation?
  end

  #: -> void
  def set_payment_params
    raise payment_error! unless @order

    @amount = @order.total_price #: BigDecimal?
    @cof = set_cof #: Symbol?
    @payment_method = set_payment_method #: Symbol?
    @espago_channel = set_espago_channel #: Symbol?
  end

  #: -> Symbol?
  def set_cof
    case params[:cof]
    when 'storing'
      :storing
    when 'unscheduled'
      :unscheduled
    end
  end

  #: -> Symbol
  def set_payment_method
    raise payment_error! unless params[:payment_method]

    case params[:payment_method]
    when 'iframe'
      :iframe
    when 'secure_web_page'
      :secure_web_page
    when 'iframe3'
      :iframe3
    when 'google_pay'
      :google_pay
    when 'apple_pay'
      :apple_pay
    when ->(v) { v.start_with?('cli') }
      :cit
    else
      raise payment_error!
    end
  end

  #: -> Symbol?
  def set_espago_channel
    case @payment_method
    when :iframe, :cit
      :elavon_cc
    when :google_pay
      :elavon_google_pay
    when :apple_pay
      :elavon_apple_pay
    end
  end

  #: -> void
  def create_payment
    raise payment_error! unless @order

    @payment = @order.payments.create(
      amount:         @amount,
      state:          'new',
      cof:            @cof,
      payment_method: @payment_method,
      espago_channel: @espago_channel,
      currency:       'PLN',
      kind:           :sale,
    ) #: ::Payment?

    raise payment_error! unless @payment&.persisted?
  end

  #: -> EspagoClient::Response[EspagoClient::Model::Charge]
  def charge_payment
    raise payment_error! unless @payment

    ::Processor::Charge::Create.new(
      payment:       @payment,
      payment_means: set_payment_means,
    ).process
  end

  #: -> (String | Hash[Symbol, untyped])?
  def set_payment_means
    return params[:card_token] if params[:card_token]

    return params[:payment_method] if params[:payment_method].starts_with?('cli')

    return google_pay_payload if params[:payment_method] == 'google_pay'

    apple_pay_payload if params[:payment_method] == 'apple_pay'
  end

  # An iFrame 3.0 charge starts in state new with a payment token, and the customer then pays on Shopik's iframe3 page.
  #: (EspagoClient::Response[EspagoClient::Model::Charge]) -> bool
  def iframe3_started?(response)
    charge = response.body
    return false unless @payment&.iframe3? && charge

    charge.new? && charge.payment_token.present?
  end

  #: (String subject, EspagoClient::Response[EspagoClient::Model::Charge]? response) -> void
  def handle_response(subject, response)
    raise payment_error! unless response

    charge = response.body
    redirect_url = charge&.redirect_url || charge&.dcc_decision_information&.redirect_url
    return redirect_to redirect_url, allow_other_host: true if redirect_url.present?

    state = charge&.state
    if SUCCESS_STATUSES.include?(state)
      handle_final_redirect(message: "#{subject.capitalize} successful!")
    elsif PENDING_STATUSES.include?(state)
      handle_final_redirect(message: "#{subject.capitalize} is being processed!", alert: true)
    elsif REJECTED_STATUSES.include?(state) || response.failure?
      handle_final_redirect(message: "#{subject.capitalize} rejected!", alert: true)
    elsif response.uncertain?
      handle_final_redirect(message: "We are experiencing an issue with your #{subject}!", alert: true)
    else
      raise payment_error!
    end
  end

  #: (message: String, ?alert: bool) -> void
  def handle_final_redirect(message:, alert: false)
    raise payment_error! unless @payment

    check_payment

    flash_type = alert ? :alert : :notice

    redirect_to order_path(@payment.order), flash_type => message
  end

  #: -> EspagoClient::Response[EspagoClient::Model::Charge]?
  def check_payment
    raise payment_error! unless @payment

    ::Processor::Charge::Check.new(@payment).process
  end

  #: -> String
  def espago_public_key
    Rails.application.credentials.dig(:espago, :public_key)
  end

  #: -> Hash[Symbol, String]
  def google_pay_payload
    {
      authMethod:      'PAN_ONLY',
      pan:             '4111111111111111',
      expirationYear:  1.year.from_now,
      expirationMonth: 1,
    }
  end

  #: -> Hash[Symbol, String]
  def apple_pay_payload
    expiration_date = Date.new(Date.current.year + 1, 1, 31).strftime('%y%m%d')

    {
      applicationPrimaryAccountNumber: '4012000000020006',
      applicationExpirationDate:       expiration_date,
      onlinePaymentCryptogram:         'p0OLurz61yKfROy808cg+FqXnCQ=',
      eciIndicator:                    '05',
    }
  end
end
