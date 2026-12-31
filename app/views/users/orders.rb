# typed: strict
# frozen_string_literal: true

class Views::Users::Orders < Views::Users::Base
  #: (orders: Enumerable[::Order]) -> void
  def initialize(orders:)
    @orders = orders
  end

  private

  # @override
  #: -> void
  def content
    h4 { 'Your Orders' }
    p { 'You have no orders yet.' } if @orders.none?
    @orders.each do |order|
      div(class: 'mb-4') do
        a(href: order_path(order), class: 'text-decoration-none text-reset') { render Components::OrderDetails.new(order:) }
      end
    end
  end
end
