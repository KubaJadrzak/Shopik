# typed: strict
# frozen_string_literal: true

# Saved payment method details.
class Components::SavedPaymentMethodCard < Components::Base
  #: (saved_payment_method: ::SavedPaymentMethod) -> void
  def initialize(saved_payment_method:)
    @saved_payment_method = saved_payment_method
  end

  #: -> void
  def view_template
    div(class: 'card shadow') do
      div(class: 'card-body') do
        h5(class: 'card-title mb-4') { 'Saved Payment Method Details' }
        details_grid
      end
    end
  end

  private

  #: -> void
  def details_grid
    saved_method = @saved_payment_method
    render Components::DetailsGrid.new do |grid|
      grid.item('Saved Payment Method Number') { saved_method.uuid }
      grid.item('Status') { render Components::StatusBadge.new(state: saved_method.state, label: saved_method.state) }
      grid.item('Last4') { saved_method.last4 }
      grid.item('First Name') { saved_method.first_name }
      grid.item('Last Name') { saved_method.last_name }
      grid.item('Espago Client ID') { saved_method.espago_client_id }
      grid.item('Card Identifier') { saved_method.card_identifier }
      grid.item('Year') { saved_method.year.to_s }
      grid.item('Month') { saved_method.month.to_s }
      grid.item('Company') { saved_method.company }
    end
  end
end
