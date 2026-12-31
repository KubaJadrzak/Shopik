# frozen_string_literal: true
# typed: strict

class UsersController < ApplicationController
  before_action :authenticate_user!
  before_action :check_unfinished_payments

  #: -> void
  def orders
    render Views::Users::Orders.new(
      orders: current_user.orders.includes(:payments, order_items: %i[product returns]).order(created_at: :desc),
    )
  end

  #: -> void
  def cards
    render Views::Users::Cards.new(cards: current_user.cards.order(created_at: :desc))
  end

  private

  #: -> void
  def check_unfinished_payments
    ::Processor::Charge::CheckPayments.new(current_user.payments.unfinished).process_later
  end
end
