# typed: strict
# frozen_string_literal: true

class Components::GooglePayModal < Components::WalletModal
  ID = 'googlePayModal'

  #: (amount: BigDecimal, email: String) -> void
  def initialize(amount:, email:)
    super(amount:)
    @email = email
  end

  private

  # @override
  #: -> String
  def modal_id = ID

  # @override
  #: -> String
  def wallet_name = 'Google Pay'

  # @override
  #: -> String
  def sheet_class = 'google-pay-sheet'

  # @override
  #: -> void
  def sheet
    top_bar
    account_row
    card_row
    bottom_bar
  end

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
      span { 'Visa •••• 0006' }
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
