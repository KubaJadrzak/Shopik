# typed: strict
# frozen_string_literal: true

class Views::Cards::Show < Views::Base
  #: (card: ::Card) -> void
  def initialize(card:)
    @card = card
  end

  #: -> void
  def view_template
    div(class: 'd-flex flex justify-content-end mb-4') do
      a(class: 'btn btn-primary me-2', href: account_cards_path) { 'Back to Saved Cards' }
    end
    render Components::SavedCardDetails.new(card: @card)
    render Components::PaymentsTable.new(payments: @card.payments)
    div(class: 'd-flex flex justify-content-end mt-4') do
      button_to 'Delete', @card,
                method: :delete, class: 'btn btn-secondary me-2', form: { data: { turbo_confirm: 'Delete this Saved Card?' } }
    end
  end
end
