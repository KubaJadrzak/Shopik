# frozen_string_literal: true
# typed: strict

require 'test_helper'

class UsersControllerTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper
  include Devise::Test::IntegrationHelpers

  test 'ACCOUNT should render without waiting for Espago, and check only the unfinished payments of the signed-in user in a job' do
    user = f.user(:create)
    payment = f.payment(:create, order: f.order(:create, user:), state: 'new', espago_charge_id: 'pay_mine')
    f.payment(:create, state: 'new', espago_charge_id: 'pay_other')
    check = stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_mine')
            .to_return(status: 200, body: { id: 'pay_mine', state: 'executed' }.to_json)
    other_check = stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_other')
    sign_in user

    get account_path

    assert_response :success
    assert_not_requested check

    perform_enqueued_jobs only: CheckPaymentsJob

    assert_requested check
    assert_not_requested other_check
    assert_equal 'executed', payment.reload.state
  end

  test 'ACCOUNT should ask before deleting the account' do
    sign_in f.user(:create)

    get account_path

    assert_select 'form[action=?][data-turbo-confirm] button', user_registration_path, text: 'Delete Account', count: 1
  end

  test 'signing in should not check any payment' do
    user = f.user(:create)
    f.payment(:create, order: f.order(:create, user:), state: 'new', espago_charge_id: 'pay_mine')
    check = stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_mine')

    post user_session_path, params: { user: { email: user.email, password: 'example123' } }

    assert_redirected_to root_path
    assert_not_requested check
  end
end
