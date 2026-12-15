# typed: strict
# frozen_string_literal: true

# The Google Pay payment sheet simulation opened by `Components::GooglePayButton`.
class Components::GooglePayModal < Components::Base
  ID = 'googlePayModal'

  #: (amount: BigDecimal, email: String) -> void
  def initialize(amount:, email:)
    @amount = amount
    @email = email
  end

  #: -> void
  def view_template
    div(class: 'modal fade', id: ID, tabindex: '-1', aria_label: 'Google Pay') do
      div(class: 'modal-dialog modal-dialog-centered google-pay-sheet') do
        div(class: 'modal-content') do
          top_bar
          account_row
          card_row
          bottom_bar
        end
      end
    end
  end

  private

  #: -> void
  def top_bar
    div(class: 'google-pay-sheet-top-bar') do
      image_tag 'google_pay_mark.svg', alt: 'Google Pay'
      button(type: 'button', class: 'btn-close', aria_label: 'Close', data: { bs_dismiss: 'modal' })
    end
  end

  #: -> void
  def account_row
    div(class: 'google-pay-sheet-row') do
      span(class: 'google-pay-sheet-avatar') { @email.first.to_s.upcase }
      span { @email }
    end
  end

  #: -> void
  def card_row
    div(class: 'google-pay-sheet-row') do
      i(class: 'bi bi-credit-card')
      span { 'Visa •••• 1111' }
    end
  end

  #: -> void
  def bottom_bar
    div(class: 'google-pay-sheet-bottom-bar') do
      div do
        div(class: 'google-pay-sheet-muted') { 'Total' }
        div(class: 'fw-medium') { number_to_currency(@amount) }
      end
      button(
        type:  'button',
        class: 'google-pay-sheet-continue',
        data:  Components::PaymentController.pay_with_wallet_on('click', wallet: 'google_pay'),
      ) { 'Continue' }
    end
  end
end
