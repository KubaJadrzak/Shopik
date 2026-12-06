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
      grid.item('Order Number') { order.uuid }
      grid.item('Status') do
        render Components::StatusBadge.new(state: order.last_payment_state, label: order.state)
      end
      grid.item('Payment Status') do
        render Components::StatusBadge.new(
          state: order.last_payment_state,
          label: order.last_payment_state&.humanize || 'N/A',
        )
      end
      grid.item('Shipping Address') { order.shipping_address }
      grid.item('Ordered at') { order.ordered_at.strftime('%b %e, %Y %l:%M %p') }
    end
  end

  #: -> void
  def items
    div(class: 'card-footer') do
      h6 { strong { 'Order Items:' } }
      table(class: 'table table-striped') do
        thead do
          tr do
            th { 'Product' }
            th { 'Price' }
            th { 'Quantity' }
            th { 'Total' }
          end
        end
        tbody do
          @order.order_items.each { |order_item| item_row(order_item) }
          total_row
        end
      end
    end
  end

  #: (::OrderItem) -> void
  def item_row(order_item)
    tr do
      td { order_item.title }
      td { number_to_currency(order_item.price_at_purchase) }
      td { order_item.quantity.to_s }
      td { number_to_currency(order_item.total_price) }
    end
  end

  #: -> void
  def total_row
    tr do
      td { b { 'Total' } }
      td
      td
      td { b { number_to_currency(@order.total_price) } }
    end
  end
end
