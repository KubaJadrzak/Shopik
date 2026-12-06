# typed: strict
# frozen_string_literal: true

# Explains and starts the verification payment that enables a saved payment method for Auto-Renew.
class Views::SavedPaymentMethods::Authorize < Views::Base
  #: (saved_payment_method: ::SavedPaymentMethod) -> void
  def initialize(saved_payment_method:)
    @saved_payment_method = saved_payment_method
  end

  #: -> void
  def view_template
    div(class: 'container', style: 'max-width: 480px') do
      div(class: 'card shadow p-4') do
        h5(class: 'mb-4 text-center') { 'Saved Payment Method Authorization' }
        explanation
        form_with url: authorize_saved_payment_method_path(@saved_payment_method) do |form|
          form.submit 'Authorize', class: 'btn btn-primary w-100'
        end
      end
    end
  end

  private

  #: -> void
  def explanation
    p(class: 'mb-4 text-center') do
      plain 'In order to authorize your Saved Payment Method for Auto-Renew functionality ' \
            'we need to perform a transaction for '
      strong { '1PLN' }
      plain '.'
      br
      br
      plain 'The transaction will be reversed immediately afterwards and your funds returned to your bank account.'
      br
      br
      plain 'This is required in order to verify your card eligibility for Auto-Renew functionality.'
    end
  end
end
