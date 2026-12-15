# typed: strict
# frozen_string_literal: true

# The Apple Pay payment sheet simulation opened by `Components::ApplePayButton`.
class Components::ApplePayModal < Components::Base
  ID = 'applePayModal'

  #: (amount: BigDecimal) -> void
  def initialize(amount:)
    @amount = amount
  end

  #: -> void
  def view_template
    div(class: 'modal fade', id: ID, tabindex: '-1', aria_label: 'Apple Pay') do
      div(class: 'modal-dialog modal-dialog-centered apple-pay-sheet') do
        div(class: 'modal-content') do
          top_bar
          payment_card
          total
          pay_button
        end
      end
    end
  end

  private

  #: -> void
  def top_bar
    div(class: 'apple-pay-sheet-top-bar') do
      image_tag 'apple_pay_mark.svg', alt: 'Apple Pay'
      button(type: 'button', class: 'apple-pay-sheet-cancel', data: { bs_dismiss: 'modal' }) { 'Cancel' }
    end
  end

  #: -> void
  def payment_card
    div(class: 'apple-pay-sheet-group') do
      div(class: 'apple-pay-sheet-card-art')
      div(class: 'flex-grow-1') do
        div(class: 'fw-semibold') { 'Visa' }
        div(class: 'apple-pay-sheet-muted') { '•••• 0006' }
      end
      i(class: 'bi bi-chevron-expand')
    end
  end

  #: -> void
  def total
    div(class: 'apple-pay-sheet-total') do
      div(class: 'apple-pay-sheet-muted') { 'Pay Shopik' }
      div(class: 'apple-pay-sheet-amount') { number_to_currency(@amount) }
    end
  end

  #: -> void
  def pay_button
    button(
      type:  'button',
      class: 'apple-pay-sheet-pay',
      data:  Components::PaymentController.pay_with_wallet_on('click', wallet: 'apple_pay'),
    ) { 'Pay' }
  end
end
