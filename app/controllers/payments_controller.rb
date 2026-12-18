# frozen_string_literal: true
# typed: strict

class PaymentsController < ApplicationController
  include Errors::PaymentErrors
  include Paymentable

  before_action :authenticate_user!
  before_action :set_payment, only: %i[show reverse refund success rejected pending iframe3]
  before_action :set_order, only: %i[new create]
  before_action :redirect_unpayable_order, only: %i[new create]
  before_action :set_cards, only: %i[new]

  #: -> void
  def new
    order = @order
    raise payment_error! unless order

    render Views::Payments::New.new(
      order:,
      cards:      @cards || [],
      public_key: espago_public_key,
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
    return redirect_unpayable_order unless @payment

    response = charge_payment
    return redirect_to iframe3_payment_path(@payment) if iframe3_started?(response)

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
end
