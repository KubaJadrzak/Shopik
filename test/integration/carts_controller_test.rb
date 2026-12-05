# frozen_string_literal: true
# typed: strict

require 'test_helper'

class CartsControllerTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    product = f.product(:create, price: 11.99, membership_price: 9.59)
    f.cart_item(:create, cart: user.cart, product: product, quantity: 3)
    user.reload
    sign_in user
  end

  test 'SHOW should display membership prices to user with active subscription' do
    f.subscription(:create, user: user, state: 'Active')

    get cart_path

    assert_select 'td', text: '$9.59'
    assert_select 'h5', text: '$28.77'
  end

  test 'SHOW should display regular prices to user without active subscription' do
    get cart_path

    assert_select 'td', text: '$11.99'
    assert_select 'h5', text: '$35.97'
  end

  private

  #: -> User
  def user
    @user ||= f.user(:create) #: User?
  end

end
