# typed: strict
# frozen_string_literal: true

# Explains the membership and starts buying it.
class Views::Subscriptions::New < Views::Base
  #: (subscription: ::Subscription, email: String) -> void
  def initialize(subscription:, email:)
    @subscription = subscription
    @email = email
  end

  #: -> void
  def view_template
    div(class: 'container', style: 'max-width: 480px') do
      div(class: 'card shadow p-4') do
        h5(class: 'mb-2 text-center') { 'Purchase Membership' }
        p(class: 'mb-4 text-center') { strong { 'Price: $4.99 / month ' } }
        p(class: 'mb-2') do
          strong(style: 'color: #9B111E;') { 'Membership' }
          plain ' grants you access to exclusive products as well as membership only discounts'
        end
        p(class: 'mb-4') do
          'Your subscription lasts one month. You can renew your subscription manually or with saved Saved Payment Method.'
        end
        form_with model: @subscription do |form|
          div(class: 'mb-4') do
            form.label :email, 'Email', class: 'form-label'
            form.email_field :email, value: @email, class: 'form-control', required: true
          end
          form.submit 'Go to Payment', class: 'btn btn-primary w-100'
        end
      end
    end
  end
end
