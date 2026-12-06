# typed: strict
# frozen_string_literal: true

# Subscription details.
class Components::SubscriptionCard < Components::Base
  #: (subscription: ::Subscription) -> void
  def initialize(subscription:)
    @subscription = subscription
  end

  #: -> void
  def view_template
    subscription = @subscription
    div(class: 'card shadow') do
      div(class: 'card-body') do
        h5(class: 'card-title mb-4') { 'Subscription Details' }
        render Components::DetailsGrid.new do |grid|
          grid.item('Subscription Number') { subscription.uuid }
          grid.item('Status') do
            render Components::StatusBadge.new(state: subscription.state, label: subscription.state)
          end
          grid.item('Payment Status') do
            render Components::StatusBadge.new(
              state: subscription.last_payment_state,
              label: subscription.last_payment_state&.humanize || 'N/A',
            )
          end
          grid.item('Start Date') { subscription.start_date&.strftime('%b %e, %Y %l:%M %p') }
          grid.item('End Date') { subscription.end_date&.strftime('%b %e, %Y %l:%M %p') }
        end
      end
    end
  end
end
