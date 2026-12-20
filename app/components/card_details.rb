# typed: strict
# frozen_string_literal: true

# Saved card details.
class Components::CardDetails < Components::Base
  #: (card: ::Card) -> void
  def initialize(card:)
    @card = card
  end

  #: -> void
  def view_template
    div(class: 'card shadow') do
      div(class: 'card-body') do
        h5(class: 'card-title mb-4') { 'Saved Card Details' }
        details_grid
      end
    end
  end

  private

  #: -> void
  def details_grid
    card = @card
    render Components::DetailsGrid.new do |grid|
      grid.item('Saved Card Number') { card.public_id }
      grid.item('Last4') { card.last4 }
      grid.item('First Name') { card.first_name }
      grid.item('Last Name') { card.last_name }
      grid.item('Espago Client ID') { card.espago_client_id }
      grid.item('Card Identifier') { card.card_identifier }
      grid.item('Expires') { Kernel.format('%<month>02d/%<year>d', month: card.month, year: card.year) }
      grid.item('Status') do
        if card.expired?
          render Components::StatusBadge.new(outcome: :failure, label: 'Expired')
        else
          render Components::StatusBadge.new(outcome: :success, label: 'Valid')
        end
      end
      grid.item('Company') { card.company }
    end
  end
end
