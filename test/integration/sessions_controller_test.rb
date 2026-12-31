# typed: strict
# frozen_string_literal: true

require 'test_helper'

class SessionsControllerTest < ActionDispatch::IntegrationTest
  test 'NEW should offer a button that signs in as the example user' do
    f.user(:create, email: 'user1@example.com', password: 'password', password_confirmation: 'password')

    get new_user_session_path
    form = css_select('form:has(button:contains("Sign in as Example User"))').sole
    post form['action'], params: form.css('input[type="hidden"]').to_h { |input| [input['name'], input['value']] }

    assert_redirected_to root_path
    get account_path
    assert_response :success
  end

  test 'CREATE should render the form with the error when the password is wrong' do
    user = f.user(:create)

    post user_session_path, params: { user: { email: user.email, password: 'wrong' } }

    assert_response 422
    assert_select '.alert', 'Invalid email or password.'
    assert_select 'form[action=?] input[type=password]', user_session_path, count: 1
  end
end
