# typed: strict
# frozen_string_literal: true

# Lets the user pick a payment method and pay for an order.
class Views::Payments::New < Views::Base
  include Phlex::Rails::Helpers::HiddenFieldTag

  PaymentController = Components::PaymentController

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
        h5(class: 'my-4 text-center') { 'Choose Payment Method' }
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
      payment_methods
      form.submit 'Process Payment', class: 'd-none', data: PaymentController.form_btn_target_anchor
    end
  end

  #: -> void
  def payment_methods
    @cards.each do |card|
      payment_method_radio(id: card.public_id, value: card.espago_client_id) do
        "**** **** **** #{card.last4} | #{card.first_name} #{card.last_name} | #{card.company}"
      end
    end
    hr
    payment_method_radio(id: 'secure_web_page', value: 'secure_web_page', checked: true) { 'Secure Web Page' }
    payment_method_radio(id: 'iframe', value: 'iframe') { 'iFrame' }
    payment_method_radio(id: 'iframe3', value: 'iframe3') { 'iFrame 3.0' }
    div(class: 'd-grid gap-2 mt-4') do
      render Components::GooglePayButton.new
      render Components::ApplePayButton.new
    end
    hr
    save_card_switch
    wallet_radio('google_pay')
    wallet_radio('apple_pay')
  end

  #: (id: String, value: String, ?checked: bool) { -> String } -> void
  def payment_method_radio(id:, value:, checked: false, &label_text)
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
      label(class: 'form-check-label', for: id, &label_text)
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

  # Hidden radios that `PaymentController#payWithWallet` checks before submitting the form.
  #: (String) -> void
  def wallet_radio(id)
    div(class: 'form-check d-none') do
      input(
        class: 'form-check-input',
        type:  'radio',
        name:  'payment_method',
        id:,
        value: id,
        data:  PaymentController.payment_method_target_anchor,
      )
    end
  end
end
