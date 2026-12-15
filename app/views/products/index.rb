# typed: strict
# frozen_string_literal: true

# The shop front with all products.
class Views::Products::Index < Views::Base
  #: (products: Enumerable[::Product]) -> void
  def initialize(products:)
    @products = products
  end

  #: -> void
  def view_template
    div(class: 'row') do
      @products.each do |product|
        render Components::ProductCard.new(product:)
      end
    end
  end
end
