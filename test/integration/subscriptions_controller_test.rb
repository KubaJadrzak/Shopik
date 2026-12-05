# frozen_string_literal: true
# typed: strict

require 'test_helper'
require 'vcr'

class SubscriptionsControllerTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    sign_in user
  end

  test 'CREATE should create subscription and redirect_to new_payment_path' do
    post subscriptions_path

    subscription = ::Subscription.first #: as !nil

    assert_equal 'New', subscription.state
    assert_equal user, subscription.user

    assert_redirected_to new_payment_path(payable_number: subscription.uuid)
  end

  test 'CREATE should raise redirect_to account_path and show alert if user have an active subscription' do
    f.subscription(:create, user: user, state: 'Active')
    post subscriptions_path

    assert_redirected_to account_path
    assert_equal 'We are experiencing an issue with your subscription!', flash[:alert]
  end

  test 'CREATE should raise redirect_to account_path and show alert if user have a pending subscription' do
    f.subscription(:create, user: user, state: 'Payment in Progress')
    post subscriptions_path

    assert_redirected_to account_path
    assert_equal 'We are experiencing an issue with your subscription!', flash[:alert]
  end

  test 'RETRY_PAYMENT should redirect_to new_payment_path with existing subscription' do
    subscription = f.subscription(:create, user: user, state: 'Payment Resigned')
    post retry_payment_subscription_path(subscription)

    assert_redirected_to new_payment_path(payable_number: subscription.uuid)
  end

  test 'RETRY_PAYMENT should raise redirect_to account_path and show alert if payment for subscription cannot be retried' do
    subscription = f.subscription(:create, user: user, state: 'Active')
    f.payment(:create, state: 'executed', payable: subscription)
    subscription.reload

    post retry_payment_subscription_path(subscription)

    assert_redirected_to account_path
    assert_equal 'We are experiencing an issue with your subscription!', flash[:alert]
  end

  private

  #: -> User
  def user
    @user ||= f.user(:create) #: User?
  end

end
