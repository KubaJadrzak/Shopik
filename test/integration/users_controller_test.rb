# frozen_string_literal: true
# typed: strict

require 'test_helper'

class UsersControllerTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper
  include Devise::Test::IntegrationHelpers

  test 'ACCOUNT should render without waiting for Espago, and check only the unfinished payments of the signed-in user in a job' do
    user = f.user(:create)
    payment = f.payment(:create, order: f.order(:create, user:), state: 'new', espago_charge_id: 'pay_mine')
    f.payment(:create, :executed, order: f.order(:create, user:), espago_charge_id: 'pay_paid')
    f.payment(:create, state: 'new', espago_charge_id: 'pay_other')
    check = stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_mine')
            .to_return(status: 200, body: { id: 'pay_mine', state: 'executed' }.to_json)
    paid_check = stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_paid')
    other_check = stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_other')
    sign_in user

    get account_path

    assert_response :success
    assert_not_requested check

    perform_enqueued_jobs only: CheckPaymentsJob

    assert_requested check
    assert_not_requested paid_check
    assert_not_requested other_check
    assert_equal 'executed', payment.reload.state
  end

  test 'ACCOUNT should list the orders of the signed-in user, the newest first' do
    user = f.user(:create)
    older = f.order(:create, user:, created_at: 1.day.ago)
    newer = f.order(:create, user:)
    f.order(:create)
    sign_in user

    get account_path

    assert_equal([order_path(newer), order_path(older)], css_select('.col-lg-9 a').map { |link| link['href'] })
  end

  test 'ACCOUNT_CARDS should list the Saved Cards of the signed-in user' do
    user = f.user(:create)
    card = f.card(:create, user:)
    f.card(:create)
    sign_in user

    get account_cards_path

    assert_equal([card_path(card)], css_select('.col-lg-9 a').map { |link| link['href'] })
  end

  test 'ACCOUNT should redirect to sign in when signed out' do
    get account_path

    assert_redirected_to new_user_session_path
  end

  test 'ACCOUNT should ask before deleting the account' do
    sign_in f.user(:create)

    get account_path

    assert_select 'form[action=?][data-turbo-confirm] button', user_registration_path, text: 'Delete Account', count: 1
  end

  test 'signing in should not check any payment' do
    user = f.user(:create)
    f.payment(:create, order: f.order(:create, user:), state: 'new', espago_charge_id: 'pay_mine')

    assert_no_enqueued_jobs only: CheckPaymentsJob do
      post user_session_path, params: { user: { email: user.email, password: 'example123' } }
    end

    assert_redirected_to root_path
  end
end
