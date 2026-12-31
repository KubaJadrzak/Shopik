# typed: strict
# frozen_string_literal: true

class ApplicationController < ActionController::Base
  allow_browser versions: :modern
  # Every page is a Phlex view that renders Components::Layout itself.
  layout false
  rescue_from PaymentError, with: :handle_payment_error
  rescue_from CardError, with: :handle_card_error
  rescue_from OrderError, with: :handle_order_error

  private

  #: (PaymentError) -> void
  def handle_payment_error(error)
    if request.xhr? || request.format.json?
      render json: { redirect_url: account_path, alert: error.message }, status: :unprocessable_entity
    else
      redirect_to account_path, alert: error.message
    end
  end

  #: (CardError) -> void
  def handle_card_error(error)
    redirect_to account_path, alert: error.message
  end

  #: (OrderError) -> void
  def handle_order_error(error)
    redirect_to account_path, alert: error.message
  end
end
