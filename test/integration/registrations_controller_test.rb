# frozen_string_literal: true
# typed: strict

require 'test_helper'

class RegistrationsControllerTest < ActionDispatch::IntegrationTest
  test 'CREATE should give new user a cart they can add products to' do
    product = f.product(:create)

    post user_registration_path, params: {
      user: {
        email:                 'new.user@example.com',
        username:              'new_user',
        password:              'password',
        password_confirmation: 'password',
      },
    }
    post add_to_cart_path(product), as: :turbo_stream

    cart = User.find_by!(email: 'new.user@example.com').cart #: as !nil
    assert_equal [product], cart.products
  end

  test 'CREATE should render the sign up form with the errors and entered values when sign up fails' do
    assert_no_difference -> { User.count } do
      post user_registration_path, params: {
        user: {
          email:                 'new.user@example.com',
          username:              'new_user',
          password:              'password',
          password_confirmation: 'different',
        },
      }
    end

    assert_response 422
    assert_select '.alert li', "Password confirmation doesn't match Password"
    assert_select 'input#user_email[value=?]', 'new.user@example.com'
    assert_select 'input#user_username[value=?]', 'new_user'
    assert_nil flash[:alert]
  end
end
