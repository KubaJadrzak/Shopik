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
        @order.order_items.each { |order_item| item_row(order_item) }
        total_row
      end
    end
  end

  private

  #: (::OrderItem) -> void
  def item_row(order_item)
    tr do
      td { order_item.title }
      td { number_to_currency(order_item.price) }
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
