# frozen_string_literal: true

require 'test_helper'

class CartsControllerTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    @user = FactoryBot.create(:user)
    product = FactoryBot.create(:product, price: 11.99, membership_price: 9.59)
    FactoryBot.create(:cart_item, cart: @user.cart, product: product, quantity: 3)
    @user.reload
    sign_in @user
  end

  test 'SHOW should display membership prices to user with active subscription' do
    FactoryBot.create(:subscription, user: @user, state: 'Active')

    get cart_path

    assert_select 'td', text: '$9.59'
    assert_select 'h5', text: '$28.77'
  end

  test 'SHOW should display regular prices to user without active subscription' do
    get cart_path

    assert_select 'td', text: '$11.99'
    assert_select 'h5', text: '$35.97'
  end
end
