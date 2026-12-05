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
end
