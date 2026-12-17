# typed: strict
# frozen_string_literal: true

# A card listing payments with links to their details.
class Components::PaymentsTable < Components::Base
  #: (payments: Enumerable[::Payment]) -> void
  def initialize(payments:)
    @payments = payments
  end

  #: -> void
  def view_template
    div(class: 'card shadow mt-4') do
      div(class: 'card-body') do
        h5(class: 'card-title mb-2') { 'Payments' }
        div(class: 'table') do
          table(class: 'table table-striped') do
            thead do
              tr do
                th { 'Payment Number' }
                th { 'State' }
              end
            end
            tbody { @payments.each { |payment| payment_row(payment) } }
          end
        end
      end
    end
  end

  private

  #: (::Payment) -> void
  def payment_row(payment)
    tr do
      td { a(href: payment_path(payment)) { payment.public_id } }
      td { payment.state.humanize }
    end
  end
end
