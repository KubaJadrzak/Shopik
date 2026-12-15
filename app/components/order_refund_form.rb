# typed: strict
# frozen_string_literal: true

# Confirms giving the money for an order back: cancelling (reversing) or returning (refunding) it.
class Components::OrderRefundForm < Components::Base
  # @param title is used as the heading and as the submit button label
  # @param url is where the form posts to
  #: (order: ::Order, title: String, url: String) -> void
  def initialize(order:, title:, url:)
    @order = order
    @title = title
    @url = url
  end

  #: -> void
  def view_template
    div(class: 'container', style: 'max-width: 480px; margin: 40px auto;') do
      div(class: 'card shadow-sm p-4') do
        div(class: 'text-center') do
          h5(class: 'mb-4') { @title }
          plain 'Your order amount was '
          strong { number_to_currency(@order.total_price) }
          hr
          refund_form
        end
      end
    end
  end

  private

  #: -> void
  def refund_form
    form_with url: @url, method: :post do |form|
      div(class: 'mb-4') { 'Your funds will be returned to the payment method used to purchase the order' }
      form.submit @title, class: 'btn btn-primary w-100 mb-2'
      whitespace
      a(class: 'btn btn-success w-100', href: order_path(@order)) { 'Abort' }
      p(class: 'text-muted mb-0') { small { 'Payments provided by Espago' } }
    end
  end
end
