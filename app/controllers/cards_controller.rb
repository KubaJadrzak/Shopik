# frozen_string_literal: true
# typed: strict

class CardsController < ApplicationController
  include Errors::CardErrors

  before_action :authenticate_user!
  before_action :set_card, only: %i[show destroy]

  #: -> void
  def show
    card = @card
    raise card_error! unless card

    render Views::Cards::Show.new(card:)
  end

  #: -> void
  def destroy
    card = @card
    raise card_error! unless card

    ::Processor::Client::Delete.new(card.espago_client_id).process
    card.destroy!

    flash[:notice] = 'We have successfully deleted your Saved Card!'
    respond_to do |format|
      format.turbo_stream do
        redirect_to account_path
      end
    end
  rescue ::Processor::Client::Delete::ClientNotDeleted
    raise card_error!('We could not delete your Saved Card. Please try again!')
  end

  private

  #: -> void
  def set_card
    @card = current_user.cards.includes(:payments).find_by(public_id: params[:public_id]) #: ::Card?
  end
end
