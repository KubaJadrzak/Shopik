# typed: strict
# frozen_string_literal: true

class Components::ApplePayModal < Components::WalletModal
  ID = 'applePayModal'

  private

  # @override
  #: -> String
  def modal_id = ID

  # @override
  #: -> String
  def wallet_name = 'Apple Pay'

  # @override
  #: -> String
  def sheet_class = 'apple-pay-sheet'

  # @override
  #: -> void
  def sheet
    top_bar
    payment_card
    total
    pay_button
  end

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
