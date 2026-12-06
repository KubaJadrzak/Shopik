# typed: strict
# frozen_string_literal: true

# A subscription with its payments.
class Views::Subscriptions::Show < Views::Base
  #: (subscription: ::Subscription) -> void
  def initialize(subscription:)
    @subscription = subscription
  end

  #: -> void
  def view_template
    turbo_stream_from @subscription
    div(class: 'd-flex flex justify-content-end mb-4') do
      a(class: 'btn btn-primary me-2', href: account_subscriptions_path) { 'Back to Subscriptions' }
      if @subscription.can_retry_payment?
        button_to 'Retry Payment', retry_payment_subscription_path(@subscription),
                  method: :post, class: 'btn btn-success', data: { turbo: false }
      end
    end
    render Components::SubscriptionCard.new(subscription: @subscription)
    render Components::PaymentsTable.new(payments: @subscription.payments)
  end
end
