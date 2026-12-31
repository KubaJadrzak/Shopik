# typed: strict
# frozen_string_literal: true

class Components::SavedCardDetails < Components::DetailsCard
  #: (card: ::Card) -> void
  def initialize(card:)
    @card = card
  end

  private

  # @override
  #: -> String
  def heading = 'Saved Card Details'

  # @override
  #: (Components::DetailsGrid grid) -> void
  def add_items(grid)
    card = @card
    grid.text('Saved Card Number', card.public_id)
    grid.text('Last4', card.last4)
    grid.text('First Name', card.first_name)
    grid.text('Last Name', card.last_name)
    grid.text('Espago Client ID', card.espago_client_id)
    grid.text('Card Identifier', card.card_identifier)
    grid.text('Expires', Kernel.format('%<month>02d/%<year>d', month: card.month, year: card.year))
    grid.item('Status') do
      if card.expired?
        render Components::StatusBadge.new(outcome: :failure, label: 'Expired')
      else
        render Components::StatusBadge.new(outcome: :success, label: 'Valid')
      end
    end
    grid.text('Company', card.company)
  end
end
