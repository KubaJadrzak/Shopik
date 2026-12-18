# typed: strict
# frozen_string_literal: true

# @requires_ancestor: ApplicationController
module Paymentable
  include Errors::PaymentErrors

  private

  #: -> void
  def set_payment
    @payment = current_user.payments.find_by(public_id: params[:public_id]) #: ::Payment?
  end

  #: -> void
  def set_order
    order_number = params[:order_number]
    raise payment_error! unless order_number.present?

    @order = current_user.orders.includes(order_items: :product).find_by(public_id: order_number) #: ::Order?
  end

  #: -> void
  def set_cards
    @cards = current_user.cards #: ::ActiveRecord::Relation?
  end

  #: -> void
  def set_payment_params
    raise payment_error! unless @order

    @amount = @order.total_price #: BigDecimal?
    @payment_method = set_payment_method #: Symbol?
    @cof = set_cof #: Symbol?
    @espago_channel = set_espago_channel #: Symbol?
    @payment_means = set_payment_means #: String?
  end

  #: -> Symbol?
  def set_cof
    :storing if params[:cof] == 'storing' && ::Payment::CARD_SAVING_METHODS.include?(@payment_method)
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

  #: -> String?
  def set_payment_means
    case @payment_method
    when :iframe
      params[:card_token]
    when :cit
      saved_card_client_id
    when :google_pay
      EspagoClient::Sandbox::GooglePayToken.new(env: Shopik.espago_env, scenario: :elavon_pan_only).to_s
    when :apple_pay
      amount = @amount #: as !nil
      EspagoClient::Sandbox::ApplePayToken.new(amount:, scenario: :elavon_success).to_s
    end
  rescue EspagoClient::Sandbox::WalletTokenError
    raise payment_error!
  end

  #: -> String
  def saved_card_client_id
    card = current_user.cards.find_by(espago_client_id: params[:payment_method]) #: ::Card?
    raise payment_error! unless card

    card.espago_client_id
  end

  #: -> void
  def redirect_unpayable_order
    order = @order
    return if order.nil? || order.payable?

    redirect_to order_path(order), alert: 'This order already has a payment!'
  end

  #: -> void
  def create_payment
    raise payment_error! unless @order

    @payment = @order.start_payment(
      amount:         @amount,
      cof:            @cof,
      payment_method: @payment_method,
      espago_channel: @espago_channel,
      payment_means:  @payment_means,
      kind:           :sale,
    ) #: ::Payment?
  end

  #: -> EspagoClient::Response[EspagoClient::Model::Charge]
  def charge_payment
    raise payment_error! unless @payment

    ::Processor::Charge::Create.new(payment: @payment).process
  end

  # An iFrame 3.0 charge starts in state new with a payment token, and the customer then pays on Shopik's iframe3 page.
  #: (EspagoClient::Response[EspagoClient::Model::Charge]) -> bool
  def iframe3_started?(response)
    charge = response.body
    return false unless @payment&.iframe3? && charge

    charge.new? && charge.payment_token.present?
  end

  #: (EspagoClient::Response[EspagoClient::Model::Charge]) -> void
  def continue_payment(response)
    charge = response.body
    redirect_url = charge&.redirect_url || charge&.dcc_decision_information&.redirect_url
    return redirect_to redirect_url, allow_other_host: true if redirect_url.present?

    finish_payment
  end

  #: -> void
  def finish_payment
    payment = check_payment

    redirect_to order_path(payment.order), payment_flash(payment)
  end

  #: (String subject, EspagoClient::Response[EspagoClient::Model::Charge]? response) { (::Payment) -> bool } -> void
  def finish_giving_back(subject, response, &given_back)
    payment = check_payment

    flash_message =
      if given_back.call(payment)
        { notice: "#{subject} successful!" }
      elsif response&.request_uncertain?
        { alert: "We are experiencing an issue with your #{subject.downcase}!" }
      else
        { alert: "#{subject} rejected!" }
      end
    redirect_to order_path(payment.order), flash_message
  end

  #: -> ::Payment
  def check_payment
    payment = @payment
    raise payment_error! unless payment

    ::Processor::Charge::Check.new(payment).process
    payment
  end

  #: (::Payment) -> Hash[Symbol, String]
  def payment_flash(payment)
    if payment.successful?
      { notice: 'Payment successful!' }
    elsif payment.refused?
      { alert: "We couldn't start your payment. Please try again!" }
    elsif payment.failed?
      { alert: 'Payment rejected!' }
    elsif payment.unconfirmed?
      { alert: 'We are experiencing an issue with your payment!' }
    else
      { alert: 'Payment is being processed!' }
    end
  end

  #: -> String
  def espago_public_key
    Rails.application.credentials.dig(:espago, :public_key)
  end
end
