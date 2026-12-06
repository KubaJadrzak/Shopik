# typed: strict
# frozen_string_literal: true

# Lets the user pick a payment method and pay for an order or a subscription.
class Views::Payments::New < Views::Base
  include Phlex::Rails::Helpers::HiddenFieldTag

  PaymentController = Components::PaymentController

  #: (payable: ::Order | ::Subscription, saved_payment_methods: Enumerable[::SavedPaymentMethod], public_key: String) -> void
  def initialize(payable:, saved_payment_methods:, public_key:)
    @payable = payable
    @saved_payment_methods = saved_payment_methods
    @public_key = public_key
  end

  #: -> void
  def view_template
    render PaymentController.new(public_key: @public_key) do
      div(class: 'card p-4') do
        h5(class: 'mb-4 text-center') { 'Choose Payment Method' }
        span(class: 'mb-4 text-center') do
          plain 'You are about to pay '
          strong { number_to_currency(@payable.amount) }
        end
        payment_form
        a(id: 'pay_btn', class: 'btn btn-primary w-100 mt-4', data: { action: PaymentController.process_payment_action }) { 'Pay' }
        p(class: 'text-center text-muted mb-0') { small { 'Payments provided by Espago' } }
      end
    end
    render Components::ApplePayModal.new(amount: @payable.amount)
  end

  private

  #: -> void
  def payment_form
    form_with url: payments_path, method: :post,
              html: { id: 'espago_form', data: merge(PaymentController.form_target_anchor, turbo: false) } do |form|
      hidden_field_tag :payable_number, @payable.uuid
      payment_methods
      form.submit 'Process Payment', class: 'd-none', data: PaymentController.form_btn_target_anchor
    end
  end

  #: -> void
  def payment_methods
    @saved_payment_methods.each do |saved_method|
      payment_method_radio(id: 'client', value: saved_method.espago_client_id, label_for: 'iframe') do
        "**** **** **** #{saved_method.last4} | #{saved_method.first_name} #{saved_method.last_name} | #{saved_method.company}"
      end
    end
    hr
    payment_method_radio(id: 'secure_web_page', value: 'secure_web_page', checked: true) { 'Secure Web Page' }
    payment_method_radio(id: 'iframe', value: 'iframe') { 'iFrame' }
    payment_method_radio(id: 'iframe3', value: 'iframe3') { 'iFrame 3.0' }
    div(class: 'mt-4') do
      render Components::GooglePayController.new(amount: @payable.amount.to_s)
      render Components::ApplePayController.new
    end
    hr
    save_card_switch
    wallet_radio('google_pay')
    wallet_radio('apple_pay')
  end

  # The saved payment method radios have always shared `id="client"` and pointed their labels at
  # the iFrame radio; kept as is so the page behaves exactly as before.
  #: (id: String, value: String, ?label_for: String, ?checked: bool) { -> String } -> void
  def payment_method_radio(id:, value:, label_for: id, checked: false, &label_text)
    div(class: 'form-check') do
      input(
        class:   'form-check-input',
        type:    'radio',
        name:    'payment_method',
        id:,
        value:,
        checked:,
        data:    merge(PaymentController.payment_method_target_anchor, PaymentController.update_payment_method_on('change')),
      )
      whitespace
      label(class: 'form-check-label', for: label_for, &label_text)
    end
  end

  #: -> void
  def save_card_switch
    div(class: 'form-check form-switch') do
      input(
        class: 'form-check-input',
        type:  'checkbox',
        role:  'switch',
        id:    'save_payment_method',
        data:  merge(PaymentController.save_card_target_anchor, PaymentController.update_save_card_on('change')),
      )
      whitespace
      label(class: 'form-check-label', for: 'save_payment_method') { 'Save card information for future payments' }
    end
  end

  # Hidden radios that the Google Pay and Apple Pay controllers check before submitting the form.
  #: (String) -> void
  def wallet_radio(id)
    div(class: 'form-check d-none') do
      input(class: 'form-check-input', type: 'radio', name: 'payment_method', id:, value: id)
    end
  end
end
