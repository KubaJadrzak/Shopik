# typed: strict
# frozen_string_literal: true

class Components::OrderItemsTable < Components::Base
  #: (order: ::Order) -> void
  def initialize(order:)
    @order = order
  end

  #: -> void
  def view_template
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
        lines.each { |order_items| item_row(order_items) }
        total_row
      end
    end
  end

  private

  #: -> Array[Array[::OrderItem]]
  def lines
    lines = @order.order_items.group_by { |order_item| [order_item.product_id, order_item.price] }
    lines.values
  end

  #: (Array[::OrderItem] order_items) -> void
  def item_row(order_items)
    order_item = order_items.first #: as !nil
    tr do
      td { order_item.title }
      td { number_to_currency(order_item.price) }
      td { order_items.size.to_s }
      td { number_to_currency(order_items.sum(BigDecimal(0), &:price)) }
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
