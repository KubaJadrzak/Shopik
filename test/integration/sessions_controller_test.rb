# frozen_string_literal: true
# typed: strict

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
end
