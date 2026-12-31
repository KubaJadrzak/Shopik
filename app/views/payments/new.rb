# typed: strict
# frozen_string_literal: true

class Views::Payments::New < Views::Base
  include Phlex::Rails::Helpers::HiddenFieldTag

  PaymentController = Components::PaymentController
  ESPAGO_FORMS = [Integration::SecureWebPage.new, Integration::Iframe3.new, Integration::Iframe.new].freeze #: Array[Integration::Base]

  #: (order: ::Order, cards: Enumerable[::Card]) -> void
  def initialize(order:, cards:)
    @order = order
    @cards = cards
  end

  #: -> void
  def view_template
    render PaymentController.new do
      div(class: 'card p-4') do
        h5(class: 'mb-4 text-center') { 'Order Summary' }
        render Components::OrderItemsTable.new(order: @order)
        h5(class: 'my-4 text-center') { 'Choose How to Pay' }
        span(class: 'mb-4 text-center') do
          plain 'You are about to pay '
          strong { number_to_currency(@order.total_price) }
        end
        payment_form
        p(class: 'text-center text-muted mb-0') { small { 'Payments provided by Espago' } }
      end
      render Components::GooglePayModal.new(order: @order)
      render Components::ApplePayModal.new(order: @order)
    end
    iframe_script
  end

  private

  #: -> void
  def payment_form
    form_with url: payments_path, html: { id: 'espago_form', data: { turbo: false } } do
      hidden_field_tag :order_number, @order.public_id
      integrations
      button(type: 'submit', id: 'pay_btn', class: 'btn btn-primary w-100 mt-4', data: PaymentController.open_iframe_on('click')) { 'Pay' }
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
      # After Back, the browser selects the earlier radio again without a change event, but before `pageshow`.
      input(
        class: 'form-check-input',
        type:  'checkbox',
        role:  'switch',
        id:    'save_card',
        name:  'save_card',
        value: 'true',
        data:  merge(PaymentController.save_card_target_anchor, PaymentController.update_save_card_on('pageshow@window')),
      )
      whitespace
      label(class: 'form-check-label', for: 'save_card') { 'Save card information for future payments' }
    end
  end

  # Espago's script reads its settings from this tag, and puts the card token into `#espago_form`, which it then submits.
  #: -> void
  def iframe_script
    script(
      async: true,
      src:   'https://js.espago.com/iframe.js',
      data:  { id: 'EspagoFrameScript', key: Shopik.espago_public_key, live: Shopik.espago_live?.to_s, button: 'Pay' },
    )
  end
end
