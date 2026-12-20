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
    assert_equal [BigDecimal('11.99')] * 3, order.order_items.map(&:price)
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

  test 'RETRY_PAYMENT should first discard the charge of an abandoned payment' do
    payment = f.payment(:create, order: f.order(:create, user: user), espago_charge_id: 'pay_1')
    order = payment.order #: as !nil
    discard = stub_discard('pay_1').to_return(status: 200, body: { id: 'pay_1', state: 'discarded' }.to_json)

    post retry_payment_order_path(order)

    assert_requested discard
    assert_redirected_to new_payment_path(order_number: order.public_id)
    assert_equal 'discarded', payment.reload.state
    assert_equal %w[discard_charge], payment.requests.map(&:action)
  end

  test 'RETRY_PAYMENT should not start a new payment while Espago cannot discard the old charge' do
    payment = f.payment(:create, order: f.order(:create, user: user), state: 'tds2_challenge', espago_charge_id: 'pay_1')
    order = payment.order #: as !nil
    stub_discard('pay_1').to_return(status: 422, body: { errors: [{ message: 'Charge is not discardable' }] }.to_json)
    stub_check('pay_1', state: 'tds2_challenge')

    post retry_payment_order_path(order)

    assert_redirected_to order_path(order)
    assert_equal 'Your last payment is still being processed. Please try again in a few minutes!', flash[:alert]
    assert_equal 'tds2_challenge', payment.reload.state
  end

  test 'RETRY_PAYMENT should notice that the old charge was paid in the meantime' do
    payment = f.payment(:create, order: f.order(:create, user: user), espago_charge_id: 'pay_1')
    order = payment.order #: as !nil
    stub_discard('pay_1').to_return(status: 422)
    stub_check('pay_1', state: 'executed')

    post retry_payment_order_path(order)

    assert_redirected_to order_path(order)
    assert_equal 'Your last payment went through, so there is nothing left to pay!', flash[:notice]
    assert_equal 'executed', payment.reload.state
  end

  test 'RETRY_PAYMENT should find an unconfirmed charge before discarding it' do
    payment = f.payment(:create, order: f.order(:create, user: user), state: 'unconfirmed', payment_method: 'iframe')
    order = payment.order #: as !nil
    stub_request(:get, "https://sandbox.espago.com/api/charges/external_id/#{payment.public_id}")
      .to_return(status: 200, body: { id: 'pay_1', state: 'tds_redirected' }.to_json)
    stub_discard('pay_1').to_return(status: 200, body: { id: 'pay_1', state: 'discarded' }.to_json)

    post retry_payment_order_path(order)

    assert_redirected_to new_payment_path(order_number: order.public_id)
    assert_equal 'discarded', payment.reload.state
  end

  test 'RETRY_PAYMENT should not start a new payment while the old one is unconfirmed' do
    payment = f.payment(:create, order: f.order(:create, user: user), state: 'unconfirmed', payment_method: 'iframe')
    order = payment.order #: as !nil
    stub_request(:get, "https://sandbox.espago.com/api/charges/external_id/#{payment.public_id}").to_return(status: 404)

    post retry_payment_order_path(order)

    assert_redirected_to order_path(order)
    assert_equal 'unconfirmed', payment.reload.state
  end

  test 'RETRY_PAYMENT should raise redirect_to account_path and show alert if order is already paid' do
    order = f.order(:create, user: user)
    f.payment(:create, :executed, order:)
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

  test 'SHOW should offer a cancellation until the order ships, and a return once it is delivered' do
    order = f.order(:create, user: user)
    f.payment(:create, :executed, order:, espago_charge_id: 'pay_1')

    stub_check('pay_1', state: 'executed', reversable: true)
    get order_path(order)
    assert_select '.badge', text: 'Preparing for Shipment', count: 1
    assert_select 'a', text: 'Cancel Order', count: 1
    assert_select 'a', text: 'Return Order', count: 0

    travel 11.seconds
    check = stub_check('pay_1', state: 'executed')
    2.times { get order_path(order) }
    assert_select '.badge', text: 'Shipped', count: 1
    assert_select 'a', text: 'Cancel Order', count: 0
    assert_select 'a', text: 'Return Order', count: 0
    assert_requested check, times: 2

    travel Order::DELIVERY_TIME
    get order_path(order)
    assert_select '.badge', text: 'Delivered', count: 1
    assert_select 'a', text: 'Return Order', count: 1
  end

  test 'SHOW should not check a payment again within ten seconds of the last check' do
    order = f.order(:create, user: user)
    f.payment(:create, :executed, order:, espago_charge_id: 'pay_1')
    check = stub_check('pay_1', state: 'executed', reversable: true)

    2.times { get order_path(order) }
    assert_response :success
    assert_requested check, times: 1

    travel 11.seconds
    get order_path(order)
    assert_requested check, times: 2
  end

  test 'SHOW should check a payment again when Espago did not answer the last check' do
    order = f.order(:create, user: user)
    payment = f.payment(:create, order:, state: 'tds_redirected', espago_charge_id: 'pay_1')
    stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_1').to_timeout
    get order_path(order)
    assert_equal 'tds_redirected', payment.reload.state

    stub_check('pay_1', state: 'executed')
    get order_path(order)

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

  #: (String espago_charge_id) -> WebMock::RequestStub
  def stub_discard(espago_charge_id)
    stub_request(:post, "https://sandbox.espago.com/api/charges/#{espago_charge_id}/discard")
  end

  #: (String espago_charge_id, state: String, ?reversable: bool?) -> WebMock::RequestStub
  def stub_check(espago_charge_id, state:, reversable: nil)
    stub_request(:get, "https://sandbox.espago.com/api/charges/#{espago_charge_id}")
      .to_return(status: 200, body: { id: espago_charge_id, state:, reversable: }.compact.to_json)
  end

  #: -> User
  def user
    @user ||= f.user(:create) #: User?
  end
end
