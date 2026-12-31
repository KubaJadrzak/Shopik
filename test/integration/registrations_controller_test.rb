# frozen_string_literal: true
# typed: strict

require 'test_helper'

class RegistrationsControllerTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  test 'CREATE should let the new user add products to the cart' do
    product = f.product(:create)

    post user_registration_path, params: {
      user: {
        email:                 'new.user@example.com',
        password:              'password',
        password_confirmation: 'password',
      },
    }
    post add_to_cart_path(product), as: :turbo_stream

    assert_equal [product], User.find_by!(email: 'new.user@example.com').cart_products
  end

  test 'CREATE should render the sign up form with the errors and entered values when sign up fails' do
    assert_no_difference -> { User.count } do
      post user_registration_path, params: {
        user: {
          email:                 'new.user@example.com',
          password:              'password',
          password_confirmation: 'different',
        },
      }
    end

    assert_response 422
    assert_select '.alert li', "Password confirmation doesn't match Password"
    assert_select 'input#user_email[value=?]', 'new.user@example.com'
    assert_nil flash[:alert]
  end

  test 'EDIT should name the minimum password length' do
    sign_in f.user(:create)

    get edit_user_registration_path

    assert_select 'small', '6 characters minimum'
  end

  test 'UPDATE should change the account and keep the user signed in' do
    user = f.user(:create)
    sign_in user

    put user_registration_path, params: {
      user: {
        email:                 'new.email@example.com',
        password:              'new password',
        password_confirmation: 'new password',
        current_password:      'example123',
      },
    }

    assert_redirected_to account_path
    assert_equal 'Your account has been updated successfully.', flash[:notice]
    assert_equal 'new.email@example.com', user.reload.email
    assert user.valid_password?('new password')
    follow_redirect!
    assert_response :success
  end

  test 'UPDATE should render the form with the errors and entered values when the current password is wrong' do
    user = f.user(:create, email: 'jan@example.com')
    sign_in user

    put user_registration_path, params: { user: { email: 'new.email@example.com', current_password: 'wrong' } }

    assert_response 422
    assert_select '.alert li', 'Current password is invalid'
    assert_select 'input#user_email[value=?]', 'new.email@example.com'
    assert_equal 'jan@example.com', user.reload.email
  end

  test 'DESTROY should delete the Espago clients of the saved cards before the account' do
    user = f.user(:create)
    f.card(:create, user:, espago_client_id: 'cli_1')
    f.card(:create, user:, espago_client_id: 'cli_2')
    first_deletion = stub_request(:delete, 'https://sandbox.espago.com/api/clients/cli_1').to_return(status: 204)
    second_deletion = stub_request(:delete, 'https://sandbox.espago.com/api/clients/cli_2').to_return(status: 204)
    sign_in user

    delete user_registration_path

    assert_requested first_deletion
    assert_requested second_deletion
    assert_not User.exists?(user.id)
    assert_equal 0, Card.count
  end

  test 'DESTROY should keep the account and the remaining cards when Espago does not delete a client' do
    user = f.user(:create)
    f.card(:create, user:, espago_client_id: 'cli_1')
    remaining = f.card(:create, user:, espago_client_id: 'cli_2')
    stub_request(:delete, 'https://sandbox.espago.com/api/clients/cli_1').to_return(status: 204)
    stub_request(:delete, 'https://sandbox.espago.com/api/clients/cli_2').to_timeout
    sign_in user

    delete user_registration_path

    assert_redirected_to account_path
    assert_equal 'We could not delete your Saved Cards, so your account is still here. Please try again!', flash[:alert]
    assert_equal [remaining], user.reload.cards.to_a
  end

  test 'DESTROY should discard the charges of unfinished payments before the account' do
    user = f.user(:create)
    payment = f.payment(:create, order: f.order(:create, user:), espago_charge_id: 'pay_1')
    f.payment(:create, :settled, order: f.order(:create, user:), espago_charge_id: 'pay_2')
    discard = stub_request(:post, 'https://sandbox.espago.com/api/charges/pay_1/discard')
              .to_return(status: 200, body: { id: 'pay_1', state: 'discarded' }.to_json)
    sign_in user

    delete user_registration_path

    assert_requested discard
    assert_not User.exists?(user.id)
    assert_not Payment.exists?(payment.id)
    assert_not Order.exists?(payment.order_id)
  end

  test 'DESTROY should keep the orders that were paid for, but not whose they were' do
    user = f.user(:create)
    delivered = f.order(:create, user:)
    payments = [
      f.payment(:create, order: delivered, state: 'rejected'),
      f.payment(:create, :settled, order: delivered),
      f.payment(:create, order: f.order(:create, user:), state: 'reversed'),
    ]
    order_return = f.order_return(:create, order: delivered)
    payments.each { |payment| f.response(:create, payment:, request: f.request(:create, payment:)) }
    f.response(:create, payment: payments.first)
    sign_in user

    delete user_registration_path

    assert_not User.exists?(user.id)
    assert_equal payments, Payment.order(:id)
    assert_equal [nil, nil], Order.pluck(:user_id)
    assert_equal [order_return], delivered.reload.returns
    assert_equal order_return.order_items, delivered.order_items
    assert_equal [0, 0], [::Request.count, ::Response.count]
  end

  test 'DESTROY should keep the account and its cards when Espago cannot discard a charge' do
    user = f.user(:create)
    f.card(:create, user:, espago_client_id: 'cli_1')
    payment = f.payment(:create, order: f.order(:create, user:), state: 'tds2_challenge', espago_charge_id: 'pay_1')
    stub_request(:post, 'https://sandbox.espago.com/api/charges/pay_1/discard').to_return(status: 422)
    stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_1')
      .to_return(status: 200, body: { id: 'pay_1', state: 'tds2_challenge' }.to_json)
    delete_client = stub_request(:delete, 'https://sandbox.espago.com/api/clients/cli_1')
    sign_in user

    delete user_registration_path

    assert_redirected_to account_path
    assert_equal 'One of your payments is not finished yet, so your account is still here. Please try again in a few minutes!', flash[:alert]
    assert_not_requested delete_client
    assert_equal 'tds2_challenge', payment.reload.state
    assert_equal 1, user.reload.cards.count
  end

  test 'DESTROY should keep the account when an unfinished payment turns out to be paid' do
    user = f.user(:create)
    order = f.order(:create, user:)
    f.payment(:create, order:, state: 'tds_redirected', espago_charge_id: 'pay_1')
    stub_request(:post, 'https://sandbox.espago.com/api/charges/pay_1/discard').to_return(status: 422)
    stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_1')
      .to_return(status: 200, body: { id: 'pay_1', state: 'executed', reversable: true }.to_json)
    sign_in user

    delete user_registration_path

    assert_redirected_to account_path
    assert_equal 'Some of your orders are still on their way or being refunded, so your account is still here. Please try again once they are done!', flash[:alert]
    assert_equal 'Preparing for Shipment', order.reload.state
    assert_equal user, order.user
  end

  test 'DESTROY should keep the account while an order is being prepared for shipment or is on its way' do
    user = f.user(:create)
    payment = f.payment(:create, :executed, order: f.order(:create, user:))
    sign_in user

    [nil, Time.current].each do |settled_at|
      payment.update!(settled_at:)

      delete user_registration_path

      assert_redirected_to account_path
      assert_equal 'Some of your orders are still on their way or being refunded, so your account is still here. Please try again once they are done!', flash[:alert]
      assert User.exists?(user.id)
    end
  end

  test 'DESTROY should keep the account while a return is being refunded' do
    user = f.user(:create)
    order = f.order(:create, user:)
    f.payment(:create, :settled, order:)
    f.order_return(:create, order:, refund_state: 'unconfirmed')
    sign_in user

    delete user_registration_path

    assert_redirected_to account_path
    assert_equal 'Some of your orders are still on their way or being refunded, so your account is still here. Please try again once they are done!', flash[:alert]
    assert User.exists?(user.id)
  end
end
