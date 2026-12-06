# typed: strict
# frozen_string_literal: true

# Saved payment method details with a switch that makes it the primary one.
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
      grid.item('Primary') { primary_toggle }
      grid.item('Company') { saved_method.company }
    end
  end

  #: -> void
  def primary_toggle
    controller = Components::PrimarySavedPaymentMethodToggleController
    render controller.new(url: toggle_primary_saved_payment_method_path(@saved_payment_method)) do
      div(class: 'form-check form-switch') do
        input(
          class:    'form-check-input',
          type:     'checkbox',
          role:     'switch',
          id:       'primary-saved-payment-method-toggle',
          checked:  @saved_payment_method.primary?,
          disabled: !@saved_payment_method.mit?,
          data:     controller.toggle_on('change'),
        )
        label(class: 'form-check-label', for: 'primary-saved-payment-method-toggle') do
          unless @saved_payment_method.mit?
            i(
              class: 'bi bi-info-circle text-muted',
              data:  { bs_toggle: 'tooltip', bs_placement: 'right' },
              title: 'You need to Authorize your Saved Payment Method in order to make it Primary',
            )
          end
        end
      end
    end
  end
end
