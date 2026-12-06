# typed: strict
# frozen_string_literal: true

# The current user's cart.
class Views::Carts::Show < Views::Base
  #: (cart: ::Cart) -> void
  def initialize(cart:)
    @cart = cart
  end

  #: -> void
  def view_template
    h5 { 'Your Cart' }
    if @cart.cart_items.any?
      items
      div(class: 'd-flex justify-content-between align-items-center') do
        turbo_frame_tag 'cart_total_price' do
          div { h5 { number_to_currency(@cart.total_price) } }
        end
        a(class: 'btn btn-primary', href: new_order_path) { 'Place Order' }
      end
    else
      p { 'Your cart is empty.' }
    end
  end

  private

  #: -> void
  def items
    table(class: 'table table-striped') do
      thead do
        tr do
          th { 'Product' }
          th { 'Price' }
          th { 'Quantity' }
          th
        end
      end
      tbody { @cart.cart_items.each { |cart_item| item_row(cart_item) } }
    end
  end

  #: (::CartItem) -> void
  def item_row(cart_item)
    tr(class: 'align-middle') do
      td { cart_item.title }
      td { number_to_currency(cart_item.unit_price) }
      td { cart_item.quantity.to_s }
      td do
        button_to cart_item_path(cart_item), method: :delete, class: 'btn' do
          i(class: 'bi bi-trash')
        end
      end
    end
  end
end
