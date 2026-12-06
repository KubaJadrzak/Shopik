# typed: strict
# frozen_string_literal: true

# Collects contact and shipping details for a new order.
class Views::Orders::New < Views::Base
  #: (order: ::Order, email: String) -> void
  def initialize(order:, email:)
    @order = order
    @email = email
  end

  #: -> void
  def view_template
    div(class: 'container', style: 'max-width: 480px') do
      div(class: 'card shadow p-4') do
        h5(class: 'mb-4 text-center') { 'Enter Your Information' }
        form_with model: @order do |form|
          div(class: 'mb-4') do
            form.label :email, 'Email', class: 'form-label'
            form.email_field :email, value: @email, class: 'form-control', required: true
          end
          div(class: 'mb-4') do
            form.label :shipping_address, 'Shipping Address', class: 'form-label'
            form.text_field :shipping_address, class: 'form-control', required: true
          end
          form.submit 'Go to Payment', class: 'btn btn-primary w-100'
        end
      end
    end
  end
end
