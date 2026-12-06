# typed: strict
# frozen_string_literal: true

# The shop front with all products.
class Views::Products::Index < Views::Base
  # @param membership whether to show membership prices
  #: (products: Enumerable[::Product], membership: bool) -> void
  def initialize(products:, membership:)
    @products = products
    @membership = membership
  end

  #: -> void
  def view_template
    div(class: 'row') do
      @products.each do |product|
        render Components::ProductCard.new(product:, membership: @membership)
      end
    end
  end
end
