# typed: strict
# frozen_string_literal: true

# The current user's cart.
class Views::Carts::Show < Views::Base
  #: (user: ::User) -> void
  def initialize(user:)
    @user = user
  end

  #: -> void
  def view_template
    h5 { 'Your Cart' }
    if @user.cart_products.empty?
      p { 'Your cart is empty.' }
    else
      items
      div(class: 'd-flex justify-content-between align-items-center') do
        turbo_frame_tag 'cart_total_price' do
          div { h5 { number_to_currency(@user.cart_total_price) } }
        end
        button_to 'Place Order', orders_path, class: 'btn btn-primary'
      end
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
      tbody { @user.cart_quantities.each { |product, quantity| item_row(product, quantity) } }
    end
  end

  #: (::Product, Integer) -> void
  def item_row(product, quantity)
    tr(class: 'align-middle') do
      td { product.title }
      td { number_to_currency(product.price) }
      td { quantity.to_s }
      td do
        button_to remove_from_cart_path(product), method: :delete, class: 'btn' do
          i(class: 'bi bi-trash')
        end
      end
    end
  end
end
