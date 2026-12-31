# frozen_string_literal: true
# typed: strict

class PaymentsController < ApplicationController
  include Errors::PaymentErrors

  before_action :authenticate_user!

  #: -> void
  def new
    order = find_order(params[:order_number])
    return redirect_unpayable_order(order) unless order.payable?

    render Views::Payments::New.new(order:, cards: current_user.cards.unexpired, public_key: espago_public_key)
  end

  #: -> void
  def show
    render Views::Payments::Show.new(payment: find_payment)
  end

  #: -> void
  def iframe3
    render Views::Payments::Iframe3.new(payment: find_payment, public_key: espago_public_key)
  end

  #: -> void
  def create
    form = PaymentForm.from_hash(params)
    payment_error! unless form.valid?

    order = find_order(form.order_number)
    return redirect_unpayable_order(order) unless order.payable?

    payment_method = PaymentMethod.from_param(form.payment_method.to_s) || payment_error!
    payment_means = payment_method.payment_means(order, form)
    payment = start_payment(order, payment_method, form)
    return redirect_unpayable_order(order) unless payment

    response = ::Processor::Charge::Create.new(payment, payment_means:).process
    return redirect_to iframe3_payment_path(payment) if iframe3_started?(payment, response)

    continue_payment(payment, response)
  end

  #: -> void
  def iframe3_callback
    finish_payment(current_user.payments.find_by(espago_charge_id: params[:espago_charge_id]) || payment_error!)
  end

  #: -> void
  def success
    finish_payment(find_payment)
  end

  #: -> void
  def pending
    finish_payment(find_payment)
  end

  #: -> void
  def rejected
    finish_payment(find_payment)
  end

  private

  #: -> ::Payment
  def find_payment
    current_user.payments.find_by(public_id: params[:public_id]) || payment_error!
  end

  #: (String?) -> ::Order
  def find_order(order_number)
    current_user.orders.includes(order_items: :product).find_by(public_id: order_number) || payment_error!
  end

  #: (::Order) -> void
  def redirect_unpayable_order(order)
    redirect_to order_path(order), alert: 'This order already has a payment!'
  end

  #: (::Order, PaymentMethod::Base, PaymentForm) -> ::Payment?
  def start_payment(order, payment_method, form)
    order.start_payment(
      amount:         order.total_price,
      payment_method: payment_method.name,
      espago_channel: payment_method.espago_channel,
      cof:            (:storing if payment_method.saves_cards? && form.save_card),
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

  #: (::Payment, EspagoClient::Response[EspagoClient::Model::Charge]) -> void
  def continue_payment(payment, response)
    charge = response.body
    redirect_url = charge&.redirect_url || charge&.dcc_decision_information&.redirect_url
    return redirect_to redirect_url, allow_other_host: true if redirect_url.present?

    finish_payment(payment)
  end

  #: (::Payment) -> void
  def finish_payment(payment)
    ::Processor::Charge::Check.new(payment).process

    redirect_to order_path(payment.order), payment_flash(payment)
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
    elsif payment.waiting_for_customer?
      { alert: "You haven't finished paying for this order." }
    else
      { alert: 'Payment is being processed!' }
    end
  end

  #: -> String
  def espago_public_key
    Rails.application.credentials.dig(:espago, :public_key)
  end
end
