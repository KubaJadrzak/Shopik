# frozen_string_literal: true
# typed: strict

require 'test_helper'

class UsersControllerTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  test 'ACCOUNT should check only the unfinished payments of the signed-in user' do
    payment = f.payment(:create, order: f.order(:create, user:), state: 'new', espago_charge_id: 'pay_mine')
    f.payment(:create, state: 'new', espago_charge_id: 'pay_other')
    check = stub_check('pay_mine')
    other_check = stub_check('pay_other')
    sign_in user

    get account_path

    assert_response :success
    assert_requested check
    assert_not_requested other_check
    assert_equal 'executed', payment.reload.state
  end

  test 'signing in should not check any payment' do
    f.payment(:create, order: f.order(:create, user:), state: 'new', espago_charge_id: 'pay_mine')
    check = stub_check('pay_mine')

    post user_session_path, params: { user: { email: user.email, password: 'example123' } }

    assert_redirected_to root_path
    assert_not_requested check
  end

  private

  #: (String espago_charge_id) -> WebMock::RequestStub
  def stub_check(espago_charge_id)
    stub_request(:get, "https://sandbox.espago.com/api/charges/#{espago_charge_id}")
      .to_return(status: 200, body: { id: espago_charge_id, state: 'executed' }.to_json)
  end

  #: -> User
  def user
    @user ||= f.user(:create) #: User?
  end
end
