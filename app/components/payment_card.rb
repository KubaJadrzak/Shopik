# typed: strict
# frozen_string_literal: true

class Components::PaymentCard < Components::DetailsCard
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
    grid.item('Payment Number') { payment.public_id }
    grid.item('Status') do
      render Components::StatusBadge.new(outcome: payment.outcome, label: payment.state.humanize)
    end
    grid.item('Settled') { payment.settled? ? 'Yes' : 'No' }
    grid.item('Integration') { Integration.of(payment).label }
    grid.item('Payment Method') { payment.payment_method&.titleize || 'N/A' }
    grid.item('Amount') { payment.amount.to_s }
    grid.item('Currency') { payment.currency }
    grid.item('Reject Reason') { payment.reject_reason || 'N/A' }
    grid.item('Issuer Response Code') { payment.issuer_response_code || 'N/A' }
    grid.item('Behaviour') { payment.behaviour || 'N/A' }
    grid.item('Card on File') { payment.cof || 'N/A' }
    grid.item('Espago Charge ID') { payment.espago_charge_id || 'N/A' }
    grid.item('Espago Client ID') { payment.espago_client_id || 'N/A' }
    grid.item('Card Identifier') { payment.card_identifier || 'N/A' }
    grid.item('Transaction ID') { payment.transaction_id }
    grid.item('Saved Card') { card_link }
    grid.item('Created at') { payment.created_at.strftime('%b %e, %Y %l:%M %p') }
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
