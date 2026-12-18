# frozen_string_literal: true
# typed: strict

require 'test_helper'
require 'vcr'

class OrdersControllerTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    sign_in user
  end

  test 'CREATE should create order, clear the cart and redirect_to new_payment_path' do
    user.cart_products << f.product(:create)
    post orders_path

    order = ::Order.first #: as !nil
    assert_redirected_to new_payment_path(order_number: order.public_id)

    assert_equal 10.00, order.total_price
    first_item = order.order_items.first #: as !nil
    assert first_item.title
    assert_empty user.reload.cart_products
    assert_equal 0.0, user.cart_total_price
  end

  test 'CREATE should charge product price' do
    socks = f.product(:create, price: 11.99)
    user.cart_products.push(socks, socks, socks)

    post orders_path

    order = ::Order.first #: as !nil
    assert_equal BigDecimal('35.97'), order.total_price
    first_item = order.order_items.first #: as !nil
    assert_equal BigDecimal('11.99'), first_item.price
    assert_equal 3, first_item.quantity
  end

  test 'CREATE should raise redirect_to account_path and show alert if cart is empty' do
    post orders_path

    assert_redirected_to account_path
    assert_equal 'We are experiencing an issue with your Order!', flash[:alert]
  end

  test 'RETRY_PAYMENT should redirect_to new_payment_path' do
    order = f.order(:create, user: user)
    f.payment(:create, order:, state: 'resigned')

    post retry_payment_order_path(order)

    assert_redirected_to new_payment_path(order_number: order.public_id)
  end

  test 'RETRY_PAYMENT should raise redirect_to account_path and show alert if order cannot be retried' do
    order = f.order(:create, user: user)
    f.payment(:create, order:)
    post retry_payment_order_path(order)

    assert_redirected_to account_path
    assert_equal 'We are experiencing an issue with your Order!', flash[:alert]
  end

  test 'CANCEL should show the cancellation of a paid order' do
    order = f.order(:create, user: user)
    f.payment(:create, :executed, order:)

    get cancel_order_path(order)

    assert_response :success
    get return_order_path(order)
    assert_redirected_to account_path
  end

  test 'RETURN should show the return of an order whose payment is settled' do
    order = f.order(:create, user: user)
    f.payment(:create, :settled, order:)

    get return_order_path(order)

    assert_response :success
    get cancel_order_path(order)
    assert_redirected_to account_path
  end

  test 'CANCEL should raise redirect_to account_path and show alert if order cannot be cancelled' do
    order = f.order(:create, user: user)
    f.payment(:create, order:)
    get cancel_order_path(order)

    assert_redirected_to account_path
    assert_equal 'We are experiencing an issue with your Order!', flash[:alert]
  end

  test 'RETURN should raise redirect_to account_path and show alert if order cannot be returned' do
    order = f.order(:create, user: user)
    f.payment(:create, order:)
    get return_order_path(order)

    assert_redirected_to account_path
    assert_equal 'We are experiencing an issue with your Order!', flash[:alert]
  end

  test 'SHOW should show the order to its owner' do
    get order_path(f.order(:create, user: user))

    assert_response :success
  end

  test 'SHOW should check the unfinished payment of the order' do
    order = f.order(:create, user: user)
    payment = f.payment(:create, order:, state: 'tds_redirected', espago_charge_id: 'pay_1')
    stub_check('pay_1', state: 'executed')

    get order_path(order)

    assert_response :success
    assert_equal 'executed', payment.reload.state
  end

  test 'SHOW should not show an order of another user' do
    get order_path(f.order(:create))

    assert_redirected_to account_path
    assert_equal 'We are experiencing an issue with your Order!', flash[:alert]
  end

  test 'RETRY_PAYMENT should not retry an order of another user' do
    order = f.order(:create)
    f.payment(:create, order:, state: 'resigned')

    post retry_payment_order_path(order)

    assert_redirected_to account_path
    assert_equal 'We are experiencing an issue with your Order!', flash[:alert]
  end

  test 'CANCEL should not show the cancellation of an order of another user' do
    order = f.order(:create)
    f.payment(:create, :executed, order:)

    get cancel_order_path(order)

    assert_redirected_to account_path
    assert_equal 'We are experiencing an issue with your Order!', flash[:alert]
  end

  test 'RETURN should not show the return of an order of another user' do
    order = f.order(:create)
    f.payment(:create, :settled, order:)

    get return_order_path(order)

    assert_redirected_to account_path
    assert_equal 'We are experiencing an issue with your Order!', flash[:alert]
  end

  private

  #: (String espago_charge_id, state: String) -> WebMock::RequestStub
  def stub_check(espago_charge_id, state:)
    stub_request(:get, "https://sandbox.espago.com/api/charges/#{espago_charge_id}")
      .to_return(status: 200, body: { id: espago_charge_id, state: }.to_json)
  end

  #: -> User
  def user
    @user ||= f.user(:create) #: User?
  end
end
