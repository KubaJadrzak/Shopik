# typed: strict
# frozen_string_literal: true

# Order details with its items.
class Components::OrderCard < Components::Base
  OUTCOMES = {
    'Payment in Progress'    => :unfinished,
    'Preparing for Shipment' => :success,
    'Shipped'                => :success,
    'Delivered'              => :success,
    'Partially Returned'     => :success,
    'Cancelled'              => :success,
    'Returned'               => :success,
  }.freeze #: Hash[String, Symbol]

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
        render Components::StatusBadge.new(outcome: OUTCOMES[order.state] || :neutral, label: order.state)
      end
      grid.item('Payment Status') do
        render Components::StatusBadge.new(
          outcome: order.last_payment&.outcome || :neutral,
          label:   order.last_payment&.state&.humanize || 'N/A',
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
