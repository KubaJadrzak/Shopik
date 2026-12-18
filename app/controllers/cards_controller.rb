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
    raise card_error! unless @card

    response = ::Processor::Client::Delete.new(@card).process

    raise card_error! unless response.client_deleted?

    flash[:notice] = 'We have successfully deleted your Saved Card!'
    respond_to do |format|
      format.turbo_stream do
        redirect_to account_path
      end
    end
  end

  private

  #: -> void
  def set_card
    @card = current_user.cards.includes(:payments).find_by(public_id: params[:public_id]) #: ::Card?
  end
end
