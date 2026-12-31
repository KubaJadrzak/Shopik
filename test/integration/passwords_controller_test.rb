# typed: strict
# frozen_string_literal: true

require 'test_helper'

class PasswordsControllerTest < ActionDispatch::IntegrationTest
  test 'CREATE should render the form with the error when no account has the email' do
    post user_password_path, params: { user: { email: 'nobody@example.com' } }

    assert_response 422
    assert_select 'h3', 'Forgot Your Password?'
    assert_select '.alert li', 'Email not found'
    assert_select 'form[action=?]', user_password_path, count: 1
  end

  test 'UPDATE should set the new password of the user who opened the reset link' do
    user = f.user(:create)
    token = user.send_reset_password_instructions

    get edit_user_password_path(reset_password_token: token)

    assert_select 'small', '6 characters minimum'
    assert_select 'input[name="user[reset_password_token]"][value=?]', token

    put user_password_path, params: {
      user: {
        reset_password_token:  token,
        password:              'new password',
        password_confirmation: 'new password',
      },
    }

    assert_redirected_to root_path
    assert user.reload.valid_password?('new password')
  end

  test 'UPDATE should render the form with the error and keep the password when the two entries differ' do
    user = f.user(:create)
    token = user.send_reset_password_instructions

    put user_password_path, params: {
      user: {
        reset_password_token:  token,
        password:              'new password',
        password_confirmation: 'different',
      },
    }

    assert_response 422
    assert_select '.alert li', "Password confirmation doesn't match Password"
    assert_select 'small', '6 characters minimum'
    assert user.reload.valid_password?('example123')
  end
end
