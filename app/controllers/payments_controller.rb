# frozen_string_literal: true
# typed: strict

class PaymentsController < ApplicationController
  include Errors::PaymentErrors

  before_action :authenticate_user!
  before_action :set_payment, only: %i[show reverse refund success rejected pending iframe3]
  before_action :set_order, only: %i[new create]
  before_action :redirect_unpayable_order, only: %i[new create]

  #: -> void
  def new
    order = @order
    raise payment_error! unless order

    render Views::Payments::New.new(order:, cards: current_user.cards.unexpired, public_key: espago_public_key)
  end

  #: -> void
  def show
    payment = @payment
    raise payment_error! unless payment

    render Views::Payments::Show.new(payment:)
  end

  #: -> void
  def iframe3
    payment = @payment
    raise payment_error! unless payment

    render Views::Payments::Iframe3.new(payment:, public_key: espago_public_key)
  end

  #: -> void
  def create
    order = @order
    payment_method = PaymentMethod.from_param(params[:payment_method].to_s)
    raise payment_error! unless order && payment_method

    payment_means = payment_method.payment_means(order, params)
    payment = start_payment(order, payment_method)
    return redirect_unpayable_order unless payment

    @payment = payment
    response = ::Processor::Charge::Create.new(payment, payment_means:).process
    return redirect_to iframe3_payment_path(payment) if iframe3_started?(payment, response)

    continue_payment(response)
  end

  #: -> void
  def reverse
    raise payment_error! unless @payment&.reversable?

    response = ::Processor::Charge::Reverse.new(@payment).process
    finish_giving_back('Cancellation', response, &:reversed?)
  end

  #: -> void
  def refund
    raise payment_error! unless @payment&.refundable?

    response = ::Processor::Charge::Refund.new(@payment).process
    finish_giving_back('Return', response, &:refunded?)
  end

  #: -> void
  def iframe3_callback
    @payment = current_user.payments.find_by(espago_charge_id: params[:espago_charge_id]) #: ::Payment?

    finish_payment
  end

  #: -> void
  def success
    finish_payment
  end

  #: -> void
  def pending
    finish_payment
  end

  #: -> void
  def rejected
    finish_payment
  end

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
  def redirect_unpayable_order
    order = @order
    return if order.nil? || order.payable?

    redirect_to order_path(order), alert: 'This order already has a payment!'
  end

  #: (::Order, PaymentMethod::Base) -> ::Payment?
  def start_payment(order, payment_method)
    order.start_payment(
      amount:         order.total_price,
      payment_method: payment_method.name,
      espago_channel: payment_method.espago_channel,
      cof:            (:storing if payment_method.saves_cards? && params[:cof] == 'storing'),
      kind:           :sale,
    )
  end

  # An iFrame 3.0 charge starts in state new with a payment token, and the customer then pays on Shopik's iframe3 page.
  #: (::Payment, EspagoClient::Response[EspagoClient::Model::Charge]) -> bool
  def iframe3_started?(payment, response)
    charge = response.body
    return false unless payment.iframe3? && charge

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
