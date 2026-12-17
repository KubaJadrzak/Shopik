# frozen_string_literal: true
# typed: strict

class PaymentsController < ApplicationController
  include Errors::PaymentErrors
  include Paymentable

  before_action :authenticate_user!
  before_action :set_payment, only: %i[show reverse refund success rejected pending iframe3]
  before_action :set_order, only: %i[new create]
  before_action :set_saved_payment_methods, only: %i[new]

  #: -> void
  def new
    order = @order
    raise payment_error! unless order

    render Views::Payments::New.new(
      order:,
      saved_payment_methods: @saved_payment_methods || [],
      public_key:            espago_public_key,
    )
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
    raise payment_error! unless @order

    set_payment_params

    create_payment

    response = charge_payment
    return redirect_to iframe3_payment_path(@payment) if iframe3_started?(response)

    handle_response('payment', response)
  end

  #: -> void
  def reverse
    raise payment_error! unless @payment&.reversable?

    handle_response('Cancellation', ::Processor::Charge::Reverse.new(@payment).process)
  end

  #: -> void
  def refund
    raise payment_error! unless @payment&.refundable?

    handle_response('Return', ::Processor::Charge::Refund.new(@payment).process)
  end

  #: -> void
  def iframe3_callback
    @payment = ::Payment.find_by(espago_payment_id: params[:espago_payment_id])
    raise payment_error! unless @payment

    handle_response('payment', check_payment)
  end

  #: -> void
  def success
    handle_final_redirect(message: 'Payment successful!')
  end

  #: -> void
  def pending
    handle_final_redirect(message: 'Payment is being processed!', alert: true)
  end

  #: -> void
  def rejected
    handle_final_redirect(message: 'Payment rejected!', alert: true)
  end
end
