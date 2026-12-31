# typed: strict
# frozen_string_literal: true

class Components::OrderDetails < Components::DetailsCard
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

  private

  # @override
  #: -> String
  def heading = 'Order Details'

  # @override
  #: (Components::DetailsGrid grid) -> void
  def add_items(grid)
    order = @order
    grid.text('Order Number', order.public_id)
    grid.item('Status') do
      render Components::StatusBadge.new(outcome: OUTCOMES[order.state] || :neutral, label: order.state)
    end
    grid.item('Payment Status') do
      render Components::StatusBadge.new(
        outcome: order.last_payment&.outcome || :neutral,
        label:   order.last_payment&.state&.humanize || 'N/A',
      )
    end
    grid.text('Ordered at', l(order.ordered_at))
  end

  # @override
  #: -> void
  def below_details
    div(class: 'card-footer') do
      h6 { strong { 'Order Items:' } }
      render Components::OrderItemsTable.new(order: @order)
    end
  end
end
