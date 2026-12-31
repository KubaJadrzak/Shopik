# typed: strict
# frozen_string_literal: true

class Components::PaymentDetails < Components::DetailsCard
  #: (payment: ::Payment) -> void
  def initialize(payment:)
    @payment = payment
  end

  private

  # @override
  #: -> String
  def heading = 'Payment Details'

  # @override
  #: (Components::DetailsGrid grid) -> void
  def add_items(grid)
    payment = @payment
    grid.text('Payment Number', payment.public_id)
    grid.item('Status') do
      render Components::StatusBadge.new(outcome: payment.outcome, label: payment.state.humanize)
    end
    grid.text('Settled', payment.settled? ? 'Yes' : 'No')
    grid.text('Integration', Integration.of(payment).label)
    grid.text('Payment Method', payment.payment_method&.titleize)
    grid.text('Amount', number_to_currency(payment.amount))
    grid.text('Currency', payment.currency)
    grid.text('Reject Reason', payment.reject_reason)
    grid.text('Issuer Response Code', payment.issuer_response_code)
    grid.text('Behaviour', payment.behaviour)
    grid.text('Card on File', payment.cof)
    grid.text('Espago Charge ID', payment.espago_charge_id)
    grid.text('Espago Client ID', payment.espago_client_id)
    grid.text('Card Identifier', payment.card_identifier)
    grid.text('Transaction ID', payment.transaction_id)
    grid.item('Saved Card') { card_link }
    grid.text('Created at', l(payment.created_at))
    grid.item('Order') do
      order = payment.order #: as !nil
      a(href: order_path(order)) { order.public_id }
    end
  end

  #: -> void
  def card_link
    card = @payment.card
    if card
      a(href: card_path(card)) { card.public_id }
    else
      plain 'N/A'
    end
  end
end
