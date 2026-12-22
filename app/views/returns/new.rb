# typed: strict
# frozen_string_literal: true

class Views::Returns::New < Views::Base
  #: (order: ::Order) -> void
  def initialize(order:)
    @order = order
  end

  #: -> void
  def view_template
    div(class: 'container', style: 'max-width: 560px; margin: 40px auto;') do
      div(class: 'card shadow-sm p-4') do
        h5(class: 'mb-2 text-center') { 'Return Items' }
        p(class: 'text-center text-muted') do
          plain 'You can return items until '
          strong { returnable_until }
        end
        return_form
      end
    end
  end

  private

  #: -> String
  def returnable_until
    until_time = @order.returnable_until #: as !nil
    until_time.strftime('%b %e, %Y %l:%M %p')
  end

  #: -> void
  def return_form
    form_with url: order_returns_path(@order), method: :post, data: { turbo: false } do |form|
      @order.returnable_items.each { |order_item| item_checkbox(order_item) }
      div(class: 'my-4 text-center') { 'We will refund the items to the payment method you paid with.' }
      form.submit 'Return Items', class: 'btn btn-primary w-100 mb-2'
      a(class: 'btn btn-secondary w-100', href: order_path(@order)) { 'Back to Order' }
    end
  end

  #: (::OrderItem) -> void
  def item_checkbox(order_item)
    id = "order_item_#{order_item.id}"
    div(class: 'form-check') do
      input(class: 'form-check-input', type: 'checkbox', name: 'order_item_ids[]', value: order_item.id.to_s, id:)
      whitespace
      label(class: 'form-check-label d-flex justify-content-between', for: id) do
        span { order_item.title }
        span { number_to_currency(order_item.price) }
      end
    end
  end
end
