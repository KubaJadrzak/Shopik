# frozen_string_literal: true
# typed: strict

class CardsController < ApplicationController
  include Errors::CardErrors

  before_action :authenticate_user!

  #: -> void
  def show
    render Views::Cards::Show.new(card: find_card)
  end

  #: -> void
  def destroy
    card = find_card
    ::Processor::Client::Delete.new(card.espago_client_id).process
    card.destroy!

    redirect_to account_path, notice: 'We have successfully deleted your Saved Card!'
  rescue ::Processor::Client::Delete::ClientNotDeleted
    card_error!('We could not delete your Saved Card. Please try again!')
  end

  private

  #: -> ::Card
  def find_card
    current_user.cards.includes(:payments).find_by(public_id: params[:public_id]) || card_error!
  end
end
