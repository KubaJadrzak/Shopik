# typed: strict
# frozen_string_literal: true

# A saved payment method with its payments.
class Views::SavedPaymentMethods::Show < Views::Base
  #: (saved_payment_method: ::SavedPaymentMethod) -> void
  def initialize(saved_payment_method:)
    @saved_payment_method = saved_payment_method
  end

  #: -> void
  def view_template
    div(class: 'd-flex flex justify-content-end mb-4') do
      a(class: 'btn btn-primary me-2', href: account_saved_payment_methods_path) { 'Back to Saved Payment Methods' }
      unless @saved_payment_method.mit?
        a(class: 'btn btn-success me-2', href: authorize_saved_payment_method_path(@saved_payment_method)) do
          'Authorize'
        end
      end
    end
    render Components::SavedPaymentMethodCard.new(saved_payment_method: @saved_payment_method)
    render Components::PaymentsTable.new(payments: @saved_payment_method.payments)
    div(class: 'd-flex flex justify-content-end mt-4') do
      button_to 'Delete', @saved_payment_method, method: :delete, class: 'btn btn-secondary me-2'
    end
  end
end
