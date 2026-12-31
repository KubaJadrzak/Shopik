# typed: strict
# frozen_string_literal: true

class Components::PaymentsTable < Components::TableCard
  #: (payments: Enumerable[::Payment]) -> void
  def initialize(payments:)
    @payments = payments
  end

  private

  # @override
  #: -> String
  def heading = 'Payments'

  # @override
  #: -> Array[String]
  def columns = ['Payment Number', 'Status']

  # @override
  #: -> void
  def rows
    @payments.each do |payment|
      tr do
        td { a(href: payment_path(payment)) { payment.public_id } }
        td { payment.state.humanize }
      end
    end
  end
end
