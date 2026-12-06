# typed: strict
# frozen_string_literal: true

# Payment details.
class Components::PaymentCard < Components::Base
  #: (payment: ::Payment) -> void
  def initialize(payment:)
    @payment = payment
  end

  #: -> void
  def view_template
    div(class: 'card shadow') do
      div(class: 'card-body') do
        h5(class: 'card-title mb-4') { 'Payment Details' }
        details_grid
      end
    end
  end

  private

  #: -> void
  def details_grid
    payment = @payment
    render Components::DetailsGrid.new do |grid|
      grid.item('Payment Number') { payment.uuid }
      grid.item('Status') do
        render Components::StatusBadge.new(state: payment.state, label: payment.state.humanize)
      end
      grid.item('Payment Method') { payment.payment_method.humanize }
      grid.item('Amount') { payment.amount.to_s }
      grid.item('Currency') { payment.currency }
      grid.item('Reject Reason') { payment.reject_reason || 'N/A' }
      grid.item('Issuer Response Code') { payment.issuer_response_code || 'N/A' }
      grid.item('Behaviour') { payment.behaviour || 'N/A' }
      grid.item('Card on File') { payment.cof || 'N/A' }
      grid.item('Espago Payment ID') { payment.espago_payment_id || 'N/A' }
      grid.item('Espago Client ID') { payment.espago_client_id || 'N/A' }
      grid.item('Card Identifier') { payment.card_identifier || 'N/A' }
      grid.item('Transaction ID') { payment.transaction_id }
      grid.item('Saved Payment Method') { saved_payment_method }
      grid.item('Created at') { payment.created_at.strftime('%b %e, %Y %l:%M %p') }
      grid.item('Payable Type') { payment.payable_type&.humanize }
      grid.item('Payable') do
        payable = payment.payable
        a(href: polymorphic_url(payable)) { payable.uuid }
      end
    end
  end

  #: -> void
  def saved_payment_method
    saved_method = @payment.saved_payment_method
    if saved_method
      a(href: saved_payment_method_path(saved_method)) { saved_method.uuid }
    else
      plain 'N/A'
    end
  end
end
