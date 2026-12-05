# frozen_string_literal: true

require 'test_helper'
require 'vcr'

class OrdersControllerTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    @user = FactoryBot.create(:user)
    sign_in @user
  end

  test 'CREATE should create order, delete cart_items and redirect_to new_payment_path' do
    FactoryBot.create(:cart_item, cart: @user.cart)
    post orders_path, params: {
      order: {
        email:            @user.email,
        shipping_address: 'Example Shipping Address',
      },
    }

    order = ::Order.first
    assert_redirected_to new_payment_path(payable_number: order.uuid)

    assert_equal 10.00, order.amount
    assert order.order_items.first.title
    assert_empty @user.cart_items
    assert_equal 0.0, @user.cart.total_price
  end

  test 'CREATE should charge membership price to user with active subscription' do
    FactoryBot.create(:subscription, user: @user, state: 'Active')
    socks = FactoryBot.create(:product, price: 11.99, membership_price: 9.59)
    poster = FactoryBot.create(:product, price: 14.00, membership_price: nil)
    FactoryBot.create(:cart_item, cart: @user.cart, product: socks, quantity: 3)
    FactoryBot.create(:cart_item, cart: @user.cart, product: poster)
    @user.reload

    post orders_path, params: { order: { email: @user.email, shipping_address: 'Example Shipping Address' } }

    order = ::Order.first
    assert_equal BigDecimal('42.77'), order.total_price
    assert_equal BigDecimal('9.59'), order.order_items.find_by(product: socks).price_at_purchase
    assert_equal BigDecimal('14.00'), order.order_items.find_by(product: poster).price_at_purchase
    assert_equal order.total_price, order.order_items.sum(BigDecimal(0), &:total_price)
  end

  test 'CREATE should charge regular price to user whose subscription is not active' do
    FactoryBot.create(:subscription, user: @user, state: 'Expired')
    socks = FactoryBot.create(:product, price: 11.99, membership_price: 9.59)
    FactoryBot.create(:cart_item, cart: @user.cart, product: socks, quantity: 3)
    @user.reload

    post orders_path, params: { order: { email: @user.email, shipping_address: 'Example Shipping Address' } }

    order = ::Order.first
    assert_equal BigDecimal('35.97'), order.total_price
    assert_equal BigDecimal('11.99'), order.order_items.first.price_at_purchase
  end

  test 'CREATE should keep cart_items if order cannot be saved' do
    FactoryBot.create(:cart_item, cart: @user.cart, quantity: 2)
    @user.reload

    post orders_path, params: { order: { email: @user.email, shipping_address: '' } }

    assert_redirected_to account_path
    assert_equal 0, ::Order.count
    assert_equal [2], @user.reload.cart_items.map(&:quantity)
  end

  test 'CREATE should raise redirect_to account_path and show alert if cart is empty' do
    post orders_path, params: {
      order: {
        email:            @user.email,
        shipping_address: 'Example Shipping Address',
      },
    }

    assert_redirected_to account_path
    assert_equal 'We are experiencing an issue with your Order!', flash[:alert]
  end

  test 'RETRY_PAYMENT should redirect_to new_payment_path' do
    order = FactoryBot.create(:order, user: @user, state: 'Payment Resigned')
    FactoryBot.create(:payment, payable: order, state: 'resigned')

    post retry_payment_order_path(order)

    assert_redirected_to new_payment_path(payable_number: order.uuid)
  end

  test 'RETRY_PAYMENT should raise redirect_to account_path and show alert if order cannot be retried' do
    order = FactoryBot.create(:order, user: @user)
    FactoryBot.create(:payment, payable: order)
    post retry_payment_order_path(order)

    assert_redirected_to account_path
    assert_equal 'We are experiencing an issue with your Order!', flash[:alert]
  end

  test 'CANCEL should raise redirect_to account_path and show alert if order cannot be cancelled' do
    order = FactoryBot.create(:order, user: @user)
    FactoryBot.create(:payment, payable: order)
    get cancel_order_path(order)

    assert_redirected_to account_path
    assert_equal 'We are experiencing an issue with your Order!', flash[:alert]
  end

  test 'RETURN should raise redirect_to account_path and show alert if order cannot be returned' do
    order = FactoryBot.create(:order, user: @user)
    FactoryBot.create(:payment, payable: order)
    get return_order_path(order)

    assert_redirected_to account_path
    assert_equal 'We are experiencing an issue with your Order!', flash[:alert]
  end
end
