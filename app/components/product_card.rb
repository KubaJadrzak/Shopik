# typed: strict
# frozen_string_literal: true

# A product tile with its price and an "Add to Cart" button.
class Components::ProductCard < Components::Base
  # @param membership whether to show the membership price, when the product has one
  #: (product: ::Product, membership: bool) -> void
  def initialize(product:, membership:)
    @product = product
    @membership = membership
  end

  #: -> void
  def view_template
    div(class: 'col-lg-6 col-xl-4') do
      div(class: 'card mb-4', style: 'height: 360px') do
        img(
          src:   image_url(image_source),
          alt:   @product.title,
          style: 'height: 160px; object-fit: contain;',
        )
        div(class: 'card-body') do
          h6(class: 'card-title') { @product.title }
          p(class: 'card-text') { @product.description.truncate(120) }
        end
        card_footer
      end
    end
  end

  private

  #: -> String
  def image_source
    filename = @product.image_filename
    filename.present? ? "products/#{filename}" : 'default_product_image.svg'
  end

  #: -> void
  def card_footer
    div(class: 'card-footer d-flex justify-content-between align-items-center') do
      membership_price = @product.membership_price
      if @membership && membership_price.present?
        span { strong { "Membership price: #{number_to_currency(membership_price)}" } }
      else
        span { strong { "Price: #{number_to_currency(@product.price)}" } }
      end
      button_to add_to_cart_path(@product), method: :post, class: 'btn btn-primary btn-sm' do
        i(class: 'bi bi-cart-plus')
        plain ' Add to Cart'
      end
    end
  end
end
