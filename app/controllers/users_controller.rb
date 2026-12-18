# frozen_string_literal: true
# typed: strict

class UsersController < ApplicationController
  before_action :authenticate_user!, only: [:account]

  #: -> void
  def account
    ::Processor::Charge::CheckUnfinished.new(current_user.payments).process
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
    when 'cards'
      Views::Users::Account.new(user:, section: 'cards', cards: user.cards.order(created_at: :desc))
    else
      Views::Users::Account.new(user:, section: 'orders', orders: user.orders.includes(order_items: :product).order(created_at: :desc))
    end
  end
end
