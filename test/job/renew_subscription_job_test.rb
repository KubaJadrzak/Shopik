# frozen_string_literal: true
# typed: strict

require 'test_helper'

class RenewSubscriptionJobTest < ActiveJob::TestCase
  test 'renew subscription when previous subscription is expired and user has primary saved payment method' do
    user = f.user(:create, auto_renew: true)
    f.saved_payment_method(:create, primary: true, user: user)
    f.subscription(:create, state: 'Expired', user: user)

    assert_difference -> { Subscription.count }, 1 do
      VCR.use_cassette('renew subscription when previous subscription is expired and user has primary saved payment method') do
        RenewSubscriptionJob.perform_now
      end
    end

    old_subscription = ::Subscription.last #: as !nil

    assert_equal 'Active', old_subscription.state
  end

  test 'does not renew subscription when user does not have previous expired subscription' do
    user = f.user(:create, auto_renew: true)
    f.saved_payment_method(:create, primary: true, user: user)
    f.subscription(:create, state: 'Active', user: user)

    assert_difference -> { Subscription.count }, 0 do
      RenewSubscriptionJob.perform_now
    end

    new_subscription = ::Subscription.last #: as !nil

    assert_equal 'Active', new_subscription.state
  end

  test 'does not renew subscription when user does not have primary saved payment method' do
    user = f.user(:create, auto_renew: true)
    f.saved_payment_method(:create, primary: false, user: user)
    f.subscription(:create, state: 'Expired', user: user)

    assert_difference -> { Subscription.count }, 0 do
      RenewSubscriptionJob.perform_now
    end

    old_subscription = ::Subscription.last #: as !nil

    assert_equal 'Expired', old_subscription.state
  end
end
