# typed: strict
# frozen_string_literal: true

class Views::Users::Cards < Views::Users::Base
  #: (cards: Enumerable[::Card]) -> void
  def initialize(cards:)
    @cards = cards
  end

  private

  # @override
  #: -> void
  def content
    h4 { 'Your Saved Cards' }
    p { 'You have no Saved Cards yet.' } if @cards.none?
    @cards.each do |card|
      div(class: 'mb-4') do
        a(href: card_path(card), class: 'text-decoration-none text-reset') { render Components::SavedCardDetails.new(card:) }
      end
    end
  end
end
