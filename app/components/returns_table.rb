# typed: strict
# frozen_string_literal: true

class Components::ReturnsTable < Components::Base
  #: (returns: Enumerable[::Return]) -> void
  def initialize(returns:)
    @returns = returns
  end

  #: -> void
  def view_template
    div(class: 'card shadow mt-4') do
      div(class: 'card-body') do
        h5(class: 'card-title mb-2') { 'Returns' }
        table(class: 'table table-striped') do
          thead do
            tr do
              th { 'Return Number' }
              th { 'Items' }
              th { 'Amount' }
              th { 'State' }
            end
          end
          tbody { @returns.each { |order_return| return_row(order_return) } }
        end
      end
    end
  end

  private

  #: (::Return) -> void
  def return_row(order_return)
    tr do
      td { order_return.public_id }
      td { order_return.order_items.map(&:title).join(', ') }
      td { number_to_currency(order_return.amount) }
      td { order_return.state.humanize }
    end
  end
end
