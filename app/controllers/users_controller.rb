# frozen_string_literal: true
# typed: strict

class UsersController < ApplicationController
  before_action :authenticate_user!, only: [:account]

  #: -> void
  def account
    UpdatePaymentStatusJob.perform_now
    FinalizePaymentJob.perform_now
    ResignPaymentJob.perform_now
    ResignOrderJob.perform_now

    render account_view(params[:section])
  end

  private

  #: (String?) -> Views::Users::Account
  def account_view(section)
    user = current_user
    case section
    when 'saved_payment_methods'
      Views::Users::Account.new(user:, section: 'saved_payment_methods', saved_payment_methods: user.saved_payment_methods.order(created_at: :desc))
    else
      Views::Users::Account.new(user:, section: 'orders', orders: user.orders.includes(order_items: :product).order(created_at: :desc))
    end
  end
end
