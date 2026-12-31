# frozen_string_literal: true
# typed: strict

require 'test_helper'

class CartsControllerTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    @user = f.user(:create) #: User
    sign_in @user
  end

  test 'SHOW should display product prices' do
    product = f.product(:create, price: 11.99)
    @user.cart_products.push(product, product, product)

    get cart_path

    assert_select 'td', text: '11.99 zł'
    assert_select 'td', text: '3'
    assert_select 'h5', text: '35.97 zł'
  end

  test 'SHOW should place the order straight from the cart' do
    @user.cart_products << f.product(:create)

    get cart_path

    assert_select 'form[action=?][method=post] button', orders_path, text: 'Place Order'
  end

  test 'ADD_PRODUCT twice should put the product in the cart with quantity 2' do
    product = f.product(:create)

    2.times { post add_to_cart_path(product) }

    assert_redirected_to root_path
    assert_equal 'Product added to cart!', flash[:notice]
    assert_equal({ product => 2 }, @user.reload.cart_quantities)
  end

  test 'REMOVE_PRODUCT should remove every copy of the product and keep the others' do
    socks = f.product(:create)
    hat = f.product(:create)
    @user.cart_products.push(socks, socks, hat)

    delete remove_from_cart_path(socks)

    assert_redirected_to cart_path
    assert_equal 'Product removed from cart!', flash[:notice]
    assert_equal({ hat => 1 }, @user.reload.cart_quantities)
  end

  test 'REMOVE_PRODUCT should respond with not found when the product is not in the cart' do
    product = f.product(:create)

    delete remove_from_cart_path(product)

    assert_response :not_found
  end

  test 'SHOW should redirect to sign in when signed out' do
    sign_out @user

    get cart_path

    assert_redirected_to new_user_session_path
  end
end
