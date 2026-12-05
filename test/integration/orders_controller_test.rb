# frozen_string_literal: true
# typed: strict

require 'test_helper'
require 'vcr'

class OrdersControllerTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    sign_in user
  end

  test 'CREATE should create order, delete cart_items and redirect_to new_payment_path' do
    f.cart_item(:create, cart: user.cart)
    post orders_path, params: {
      order: {
        email:            user.email,
        shipping_address: 'Example Shipping Address',
      },
    }

    order = ::Order.first #: as !nil
    assert_redirected_to new_payment_path(payable_number: order.uuid)

    assert_equal 10.00, order.amount
    first_item = order.order_items.first #: as !nil
    assert first_item.title
    assert_empty user.cart_items
    cart = user.cart #: as !nil
    assert_equal 0.0, cart.total_price
  end

  test 'CREATE should charge membership price to user with active subscription' do
    f.subscription(:create, user: user, state: 'Active')
    socks = f.product(:create, price: 11.99, membership_price: 9.59)
    poster = f.product(:create, price: 14.00, membership_price: nil)
    f.cart_item(:create, cart: user.cart, product: socks, quantity: 3)
    f.cart_item(:create, cart: user.cart, product: poster)
    user.reload

    post orders_path, params: { order: { email: user.email, shipping_address: 'Example Shipping Address' } }

    order = ::Order.first #: as !nil
    assert_equal BigDecimal('42.77'), order.total_price
    socks_item = order.order_items.find_by(product: socks) #: as !nil
    poster_item = order.order_items.find_by(product: poster) #: as !nil
    assert_equal BigDecimal('9.59'), socks_item.price_at_purchase
    assert_equal BigDecimal('14.00'), poster_item.price_at_purchase
    assert_equal order.total_price, order.order_items.sum(BigDecimal(0), &:total_price)
  end

  test 'CREATE should charge regular price to user whose subscription is not active' do
    f.subscription(:create, user: user, state: 'Expired')
    socks = f.product(:create, price: 11.99, membership_price: 9.59)
    f.cart_item(:create, cart: user.cart, product: socks, quantity: 3)
    user.reload

    post orders_path, params: { order: { email: user.email, shipping_address: 'Example Shipping Address' } }

    order = ::Order.first #: as !nil
    assert_equal BigDecimal('35.97'), order.total_price
    first_item = order.order_items.first #: as !nil
    assert_equal BigDecimal('11.99'), first_item.price_at_purchase
  end

  test 'CREATE should keep cart_items if order cannot be saved' do
    f.cart_item(:create, cart: user.cart, quantity: 2)
    user.reload

    post orders_path, params: { order: { email: user.email, shipping_address: '' } }

    assert_redirected_to account_path
    assert_equal 0, ::Order.count
    assert_equal [2], user.reload.cart_items.map(&:quantity)
  end

  test 'CREATE should raise redirect_to account_path and show alert if cart is empty' do
    post orders_path, params: {
      order: {
        email:            user.email,
        shipping_address: 'Example Shipping Address',
      },
    }

    assert_redirected_to account_path
    assert_equal 'We are experiencing an issue with your Order!', flash[:alert]
  end

  test 'RETRY_PAYMENT should redirect_to new_payment_path' do
    order = f.order(:create, user: user, state: 'Payment Resigned')
    f.payment(:create, payable: order, state: 'resigned')

    post retry_payment_order_path(order)

    assert_redirected_to new_payment_path(payable_number: order.uuid)
  end

  test 'RETRY_PAYMENT should raise redirect_to account_path and show alert if order cannot be retried' do
    order = f.order(:create, user: user)
    f.payment(:create, payable: order)
    post retry_payment_order_path(order)

    assert_redirected_to account_path
    assert_equal 'We are experiencing an issue with your Order!', flash[:alert]
  end

  test 'CANCEL should raise redirect_to account_path and show alert if order cannot be cancelled' do
    order = f.order(:create, user: user)
    f.payment(:create, payable: order)
    get cancel_order_path(order)

    assert_redirected_to account_path
    assert_equal 'We are experiencing an issue with your Order!', flash[:alert]
  end

  test 'RETURN should raise redirect_to account_path and show alert if order cannot be returned' do
    order = f.order(:create, user: user)
    f.payment(:create, payable: order)
    get return_order_path(order)

    assert_redirected_to account_path
    assert_equal 'We are experiencing an issue with your Order!', flash[:alert]
  end

  private

  #: -> User
  def user
    @user ||= f.user(:create) #: User?
  end

end
