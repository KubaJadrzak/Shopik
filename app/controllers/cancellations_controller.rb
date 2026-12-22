# typed: strict
# frozen_string_literal: true

class CancellationsController < ApplicationController
  include Errors::OrderErrors

  before_action :authenticate_user!

  #: -> void
  def create
    order = current_user.orders.find_by(public_id: params[:order_public_id]) #: ::Order?
    raise order_error! unless order&.cancellable?

    outcome = ::Processor::Cancellation::Create.new(order).process
    redirect_to order_path(order), cancellation_flash(outcome)
  end

  private

  #: (Symbol outcome) -> Hash[Symbol, String]
  def cancellation_flash(outcome)
    case outcome
    when :cancelled then { notice: 'Cancellation successful!' }
    when :shipped then { alert: 'Your order has already shipped, so it can no longer be cancelled.' }
    when :in_progress then { alert: 'Your payment is still being processed. Please try again in a few minutes!' }
    when :uncertain then { alert: 'We are experiencing an issue with your cancellation!' }
    else { alert: 'Cancellation rejected!' }
    end
  end
end
