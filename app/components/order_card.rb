# typed: strict
# frozen_string_literal: true

# Order details with its items.
class Components::OrderCard < Components::Base
  #: (order: ::Order) -> void
  def initialize(order:)
    @order = order
  end

  #: -> void
  def view_template
    div(class: 'card shadow') do
      div(class: 'card-body') do
        h5(class: 'card-title mb-4') { 'Order Details' }
        details_grid
      end
      items
    end
  end

  private

  #: -> void
  def details_grid
    order = @order
    render Components::DetailsGrid.new do |grid|
      grid.item('Order Number') { order.public_id }
      grid.item('Status') do
        render Components::StatusBadge.new(state: order.last_payment_state, label: order.state)
      end
      grid.item('Payment Status') do
        render Components::StatusBadge.new(
          state: order.last_payment_state,
          label: order.last_payment_state&.humanize || 'N/A',
        )
      end
      grid.item('Ordered at') { order.ordered_at.strftime('%b %e, %Y %l:%M %p') }
    end
  end

  #: -> void
  def items
    div(class: 'card-footer') do
      h6 { strong { 'Order Items:' } }
      render Components::OrderItemsTable.new(order: @order)
    end
  end
end
