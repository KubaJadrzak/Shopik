# typed: strict
# frozen_string_literal: true

class Views::Payments::New < Views::Base
  include Phlex::Rails::Helpers::HiddenFieldTag

  PaymentController = Components::PaymentController
  ESPAGO_FORMS = [Integration::SecureWebPage.new, Integration::Iframe3.new, Integration::Iframe.new].freeze #: Array[Integration::Base]

  #: (order: ::Order, cards: Enumerable[::Card], public_key: String) -> void
  def initialize(order:, cards:, public_key:)
    @order = order
    @cards = cards
    @public_key = public_key
  end

  #: -> void
  def view_template
    render PaymentController.new(public_key: @public_key) do
      div(class: 'card p-4') do
        h5(class: 'mb-4 text-center') { 'Order Summary' }
        render Components::OrderItemsTable.new(order: @order)
        h5(class: 'my-4 text-center') { 'Choose How to Pay' }
        span(class: 'mb-4 text-center') do
          plain 'You are about to pay '
          strong { number_to_currency(@order.total_price) }
        end
        payment_form
        a(id: 'pay_btn', class: 'btn btn-primary w-100 mt-4', data: { action: PaymentController.process_payment_action }) { 'Pay' }
        p(class: 'text-center text-muted mb-0') { small { 'Payments provided by Espago' } }
      end
      user = @order.user #: as !nil
      render Components::GooglePayModal.new(amount: @order.total_price, email: user.email)
      render Components::ApplePayModal.new(amount: @order.total_price)
    end
  end

  private

  #: -> void
  def payment_form
    form_with url: payments_path, method: :post,
              html: { id: 'espago_form', data: merge(PaymentController.form_target_anchor, turbo: false) } do |form|
      hidden_field_tag :order_number, @order.public_id
      integrations
      form.submit 'Process Payment', class: 'd-none', data: PaymentController.form_btn_target_anchor
    end
  end

  #: -> void
  def integrations
    @cards.each do |card|
      integration_radio(card.public_id, "**** **** **** #{card.last4} | #{card.first_name} #{card.last_name} | #{card.company}")
    end
    hr
    ESPAGO_FORMS.each do |integration|
      integration_radio(integration.name, integration.label, checked: integration.name == 'secure_web_page')
    end
    save_card_switch
    hr
    div(class: 'd-grid gap-2') do
      render Components::GooglePayButton.new
      render Components::ApplePayButton.new
    end
    wallet_radio('google_pay')
    wallet_radio('apple_pay')
  end

  #: (String value, String text, ?checked: bool) -> void
  def integration_radio(value, text, checked: false)
    div(class: 'form-check') do
      input(
        class:   'form-check-input',
        type:    'radio',
        name:    'integration',
        id:      value,
        value:,
        checked:,
        data:    merge(PaymentController.integration_target_anchor, PaymentController.update_save_card_on('change')),
      )
      whitespace
      label(class: 'form-check-label', for: value) { text }
    end
  end

  #: -> void
  def save_card_switch
    div(class: 'form-check form-switch mt-3') do
      input(
        class: 'form-check-input',
        type:  'checkbox',
        role:  'switch',
        id:    'save_card',
        name:  'save_card',
        value: 'true',
        data:  PaymentController.save_card_target_anchor,
      )
      whitespace
      label(class: 'form-check-label', for: 'save_card') { 'Save card information for future payments' }
    end
  end

  # Hidden radios that `PaymentController#payWithWallet` checks before submitting the form.
  #: (String) -> void
  def wallet_radio(id)
    div(class: 'form-check d-none') do
      input(
        class: 'form-check-input',
        type:  'radio',
        name:  'integration',
        id:,
        value: id,
        data:  PaymentController.integration_target_anchor,
      )
    end
  end
end
