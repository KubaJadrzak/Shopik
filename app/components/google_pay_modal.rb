# typed: strict
# frozen_string_literal: true

class Components::GooglePayModal < Components::WalletModal
  ID = 'googlePayModal'

  private

  # @override
  #: -> String
  def modal_id = ID

  # @override
  #: -> Integration::GooglePay
  def integration = Integration::GooglePay.new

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
    user = @order.user #: as !nil
    div(class: 'google-pay-sheet-row') do
      span(class: 'google-pay-sheet-avatar') { user.email.first.to_s.upcase }
      span { user.email }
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
        div(class: 'fw-medium') { number_to_currency(@order.total_price) }
      end
      pay_button('Continue', 'google-pay-sheet-continue')
    end
  end
end
