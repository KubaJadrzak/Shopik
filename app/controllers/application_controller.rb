# frozen_string_literal: true
# typed: true


class ApplicationController < ActionController::Base
  extend T::Sig
  include Pagy::Backend

  allow_browser versions: :modern
  # Pages are Phlex views (app/views) that render Components::Layout themselves
  layout false
  rescue_from PaymentError, with: :handle_payment_error
  rescue_from SavedPaymentMethodError, with: :handle_saved_payment_method_error
  rescue_from SubscriptionError, with: :handle_subscription_error
  rescue_from OrderError, with: :handle_order_error
  rescue_from GenericError, with: :handle_generic_error

  def after_sign_in_path_for(resource)
    UpdatePaymentStatusJob.perform_now
    FinalizePaymentJob.perform_now
    ResignPaymentJob.perform_now
    ResignOrderJob.perform_now
    ExpireSubscriptionJob.perform_now
    super
  end

  private


  def handle_payment_error(error)
    redirect_url = account_path
    alert_message = error.message

    if request.xhr? || request.format.json?
      render json: { redirect_url: redirect_url, alert: alert_message }, status: :unprocessable_entity
    else

      redirect_to redirect_url, alert: alert_message
    end
  end

  def handle_saved_payment_method_error(error)
    redirect_to account_path, alert: error.message
  end

  def handle_subscription_error(error)
    redirect_to account_path, alert: error.message
  end

  def handle_order_error(error)
    redirect_to account_path, alert: error.message
  end

  def handle_generic_error(error)
    redirect_to root_path, alert: error.message
  end

end
