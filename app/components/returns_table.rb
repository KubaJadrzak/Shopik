# typed: strict
# frozen_string_literal: true

class Components::ReturnsTable < Components::TableCard
  #: (returns: Enumerable[::Return]) -> void
  def initialize(returns:)
    @returns = returns
  end

  private

  # @override
  #: -> String
  def heading = 'Returns'

  # @override
  #: -> Array[String]
  def columns = ['Return Number', 'Items', 'Amount', 'Refund']

  # @override
  #: -> void
  def rows
    @returns.each do |order_return|
      tr do
        td { order_return.public_id }
        td { order_return.order_items.map(&:title).join(', ') }
        td { number_to_currency(order_return.amount) }
        td { order_return.refund_state.humanize }
      end
    end
  end
end
