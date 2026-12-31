# frozen_string_literal: true
# typed: strict

class PaymentsController < ApplicationController
  before_action :authenticate_user!

  #: -> void
  def new
    order = find_order(params[:order_number])
    return payment_not_accepted(order) unless order.accepts_payment?

    render Views::Payments::New.new(order:, cards: current_user.cards.unexpired)
  end

  #: -> void
  def show
    render Views::Payments::Show.new(payment: find_payment)
  end

  #: -> void
  def iframe3
    render Views::Payments::Iframe3.new(payment: find_payment)
  end

  #: -> void
  def create
    form = PaymentForm.from_hash(params)
    raise PaymentError unless form.valid?

    order = find_order(form.order_number)
    return payment_not_accepted(order) unless order.accepts_payment?

    integration = Integration.from_param(form.integration.to_s) || raise(PaymentError)
    payment_means = integration.payment_means(order, form)
    payment = order.start_payment(integration, card: integration.saved_card(order, form), save_card: form.save_card)
    return payment_not_accepted(order) unless payment

    charge = ::Processor::Charge::Create.new(payment, payment_means:).process.body
    next_page = integration.next_page(payment, charge) if charge
    return redirect_to next_page, allow_other_host: true if next_page.present?

    finish_payment(payment)
  end

  #: -> void
  def iframe3_callback
    finish_payment(current_user.payments.find_by(espago_charge_id: params[:espago_charge_id]) || raise(PaymentError))
  end

  #: -> void
  def success
    finish_payment(find_payment)
  end

  #: -> void
  def rejected
    finish_payment(find_payment)
  end

  private

  #: -> ::Payment
  def find_payment
    current_user.payments.find_by(public_id: params[:public_id]) || raise(PaymentError)
  end

  #: (String?) -> ::Order
  def find_order(order_number)
    current_user.orders.includes(order_items: :product).find_by(public_id: order_number) || raise(PaymentError)
  end

  #: (::Order) -> void
  def payment_not_accepted(order)
    redirect_to order_path(order), alert: order.cancelled? ? 'This order was cancelled!' : 'This order already has a payment!'
  end

  #: (::Payment) -> void
  def finish_payment(payment)
    ::Processor::Charge::Check.new(payment).process

    redirect_to order_path(payment.order), payment_flash(payment)
  end

  #: (::Payment) -> Hash[Symbol, String]
  def payment_flash(payment)
    if payment.card_not_saved?
      { notice: "Payment successful, but we couldn't save your card." }
    elsif payment.successful?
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
end
