# typed: strict
# frozen_string_literal: true

# Top navigation with links to the shop, the cart and the account.
class Components::Navbar < Components::Base
  #: (user: User?) -> void
  def initialize(user:)
    @user = user
  end

  #: -> void
  def view_template
    nav(class: 'navbar') do
      div(class: 'container-fluid mt-2') do
        a(href: '/', class: 'navbar-brand') do
          image_tag 'home.svg', alt: 'Logo', class: 'navbar-icon'
        end
        div do
          a(class: 'navbar-brand position-relative', href: cart_path) do
            image_tag 'shopping_cart.svg', alt: 'Cart', class: 'navbar-icon'
            whitespace
            cart_quantity
          end
          whitespace
          a(class: 'navbar-brand', href: account_path) do
            image_tag 'account.svg', alt: 'Account', class: 'navbar-icon'
          end
        end
      end
    end
  end

  private

  #: -> void
  def cart_quantity
    user = @user
    return unless user

    count = user.cart_products.size
    return if count <= 0

    span(class: 'position-absolute top-0 start-100 translate-middle badge rounded-pill bg-dark') do
      count.to_s
    end
  end
end
