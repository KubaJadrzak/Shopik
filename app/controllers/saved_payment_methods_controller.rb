# frozen_string_literal: true
# typed: strict

class SavedPaymentMethodsController < ApplicationController
  include Errors::SavedPaymentMethodErrors

  before_action :set_saved_payment_method, only: %i[show destroy]
  before_action :authenticate_user!

  #: -> void
  def show
    saved_payment_method = @saved_payment_method
    raise saved_payment_method_error! unless saved_payment_method

    render Views::SavedPaymentMethods::Show.new(saved_payment_method:)
  end

  #: -> void
  def destroy
    raise saved_payment_method_error! unless @saved_payment_method

    response = ::ClientProcessor::Delete.new(@saved_payment_method).process

    raise saved_payment_method_error! unless response.communication_success?

    flash[:notice] = 'We have successfully deleted your Saved Payment Method!'
    respond_to do |format|
      format.turbo_stream do
        redirect_to account_path
      end
    end
  end

  private

  #: -> void
  def set_saved_payment_method
    @saved_payment_method = ::SavedPaymentMethod.includes(:payments).find_by(uuid: params[:uuid]) #: ::SavedPaymentMethod?
  end
end
