# frozen_string_literal: true
# typed: strict

require 'test_helper'
require 'vcr'

class OrdersControllerTest < ActionDispatch::IntegrationTest
  include ActiveJob::TestHelper
  include Devise::Test::IntegrationHelpers

  setup do
    @user = f.user(:create) #: User
    sign_in @user
  end

  test 'CREATE should create order, clear the cart and redirect_to new_payment_path' do
    @user.cart_products << f.product(:create)
    post orders_path

    order = ::Order.first #: as !nil
    assert_redirected_to new_payment_path(order_number: order.public_id)

    assert_equal 10.00, order.total_price
    first_item = order.order_items.first #: as !nil
    assert first_item.title
    assert_empty @user.reload.cart_products
    assert_equal 0.0, @user.cart_total_price
  end

  test 'CREATE should charge product price' do
    socks = f.product(:create, price: 11.99)
    @user.cart_products.push(socks, socks, socks)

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
    order = f.order(:create, user: @user)
    f.payment(:create, order:, state: 'resigned')

    post retry_payment_order_path(order)

    assert_redirected_to new_payment_path(order_number: order.public_id)
  end

  test 'RETRY_PAYMENT should first discard the charge of a payment that waits for its customer' do
    order = f.order(:create, user: @user)
    payment = f.payment(:create, order:, espago_charge_id: 'pay_1')
    discard = stub_request(:post, 'https://sandbox.espago.com/api/charges/pay_1/discard')
              .to_return(status: 200, body: { id: 'pay_1', state: 'discarded' }.to_json)

    post retry_payment_order_path(order)

    assert_requested discard
    assert_redirected_to new_payment_path(order_number: order.public_id)
    assert_equal 'discarded', payment.reload.state
    assert_equal %w[discard_charge], payment.requests.map(&:action)
  end

  test 'RETRY_PAYMENT should not start a new payment while Espago cannot discard the old charge' do
    order = f.order(:create, user: @user)
    payment = f.payment(:create, order:, state: 'tds2_challenge', espago_charge_id: 'pay_1')
    stub_request(:post, 'https://sandbox.espago.com/api/charges/pay_1/discard')
      .to_return(status: 422, body: { errors: [{ message: 'Charge is not discardable' }] }.to_json)
    stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_1')
      .to_return(status: 200, body: { id: 'pay_1', state: 'tds2_challenge' }.to_json)

    post retry_payment_order_path(order)

    assert_redirected_to order_path(order)
    assert_equal 'Your last payment is still being processed. Please try again in a few minutes!', flash[:alert]
    assert_equal 'tds2_challenge', payment.reload.state
  end

  test 'RETRY_PAYMENT should notice that the old charge was paid in the meantime' do
    order = f.order(:create, user: @user)
    payment = f.payment(:create, order:, espago_charge_id: 'pay_1')
    stub_request(:post, 'https://sandbox.espago.com/api/charges/pay_1/discard').to_return(status: 422)
    stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_1')
      .to_return(status: 200, body: { id: 'pay_1', state: 'executed' }.to_json)

    post retry_payment_order_path(order)

    assert_redirected_to order_path(order)
    assert_equal 'Your last payment went through, so there is nothing left to pay!', flash[:notice]
    assert_equal 'executed', payment.reload.state
  end

  test 'RETRY_PAYMENT should find an unconfirmed charge before discarding it' do
    order = f.order(:create, user: @user)
    payment = f.payment(:create, order:, state: 'unconfirmed', integration: 'iframe')
    stub_request(:get, "https://sandbox.espago.com/api/charges/external_id/#{payment.public_id}")
      .to_return(status: 200, body: { id: 'pay_1', state: 'tds_redirected' }.to_json)
    stub_request(:post, 'https://sandbox.espago.com/api/charges/pay_1/discard')
      .to_return(status: 200, body: { id: 'pay_1', state: 'discarded' }.to_json)

    post retry_payment_order_path(order)

    assert_redirected_to new_payment_path(order_number: order.public_id)
    assert_equal 'discarded', payment.reload.state
  end

  test 'RETRY_PAYMENT should not start a new payment while the old one is unconfirmed' do
    order = f.order(:create, user: @user)
    payment = f.payment(:create, order:, state: 'unconfirmed', integration: 'iframe')
    stub_request(:get, "https://sandbox.espago.com/api/charges/external_id/#{payment.public_id}").to_return(status: 404)

    post retry_payment_order_path(order)

    assert_redirected_to order_path(order)
    assert_equal 'unconfirmed', payment.reload.state
  end

  test 'RETRY_PAYMENT should raise redirect_to account_path and show alert if order is already paid' do
    order = f.order(:create, user: @user)
    f.payment(:create, :executed, order:)

    post retry_payment_order_path(order)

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

  test 'SHOW should show the order to its owner' do
    get order_path(f.order(:create, user: @user))

    assert_response :success
  end

  test 'SHOW should not show an order of another user' do
    get order_path(f.order(:create))

    assert_redirected_to account_path
    assert_equal 'We are experiencing an issue with your Order!', flash[:alert]
  end

  test 'SHOW should offer to pay for an order without payments and to retry one whose payment failed, unless it is cancelled' do
    order = f.order(:create, user: @user)

    get order_path(order)

    assert_select 'a[href=?]', new_payment_path(order_number: order.public_id), text: 'Pay', count: 1
    assert_select 'button', text: 'Retry Payment', count: 0

    f.payment(:create, order:, state: 'rejected')
    get order_path(order)

    assert_select 'a', text: 'Pay', count: 0
    assert_select 'button', text: 'Retry Payment', count: 1

    order.update!(cancelled_at: Time.current)
    get order_path(order)

    assert_select 'a', text: 'Pay', count: 0
    assert_select 'button', text: 'Retry Payment', count: 0
    assert_select 'button', text: 'Cancel Order', count: 0
  end

  test 'SHOW should offer a cancellation until the order ships, and a return once it is delivered' do
    freeze_time
    order = f.order(:create, user: @user)
    payment = f.payment(:create, :executed, order:)

    get order_path(order)

    assert_select '.badge', text: 'Preparing for Shipment', count: 1
    assert_select 'form[action=?][data-turbo-confirm] button', order_cancellation_path(order), text: 'Cancel Order', count: 1
    assert_select 'a', text: 'Return Items', count: 0

    payment.update!(settled_at: Time.current)
    get order_path(order)

    assert_select '.badge', text: 'Shipped', count: 1
    assert_select 'button', text: 'Cancel Order', count: 0
    assert_select 'a', text: 'Return Items', count: 0

    travel Order::DELIVERY_TIME
    get order_path(order)

    assert_select '.badge', text: 'Delivered', count: 1
    assert_select 'a[href=?]', new_order_return_path(order), text: 'Return Items', count: 1
  end

  test 'SHOW should list the returns of the order' do
    order = f.order(:create, user: @user)
    f.payment(:create, :settled, order:)
    order_return = f.order_return(:create, order:, amount: 10.00, refund_state: 'unconfirmed')

    get order_path(order)

    rows = css_select('table:has(th:contains("Return Number")) tbody tr').map { |row| row.css('td').map(&:text) }
    assert_equal [[order_return.public_id, order.order_items.sole.title, '10.00 zł', 'Unconfirmed']], rows
  end

  test 'SHOW should render the order without waiting for Espago, and check its payment in a job' do
    order = f.order(:create, user: @user)
    payment = f.payment(:create, order:, state: 'tds_redirected', espago_charge_id: 'pay_1')
    check = stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_1')
            .to_return(status: 200, body: { id: 'pay_1', state: 'executed' }.to_json)

    get order_path(order)

    assert_response :success
    assert_not_requested check

    perform_enqueued_jobs only: CheckPaymentsJob

    assert_equal 'executed', payment.reload.state
  end

  test 'SHOW should not check a payment again within ten seconds of the last check' do
    order = f.order(:create, user: @user)
    f.payment(:create, :executed, order:, espago_charge_id: 'pay_1')
    check = stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_1')
            .to_return(status: 200, body: { id: 'pay_1', state: 'executed', reversable: true }.to_json)

    get order_path(order)
    perform_enqueued_jobs only: CheckPaymentsJob

    assert_requested check, times: 1
    assert_no_enqueued_jobs(only: CheckPaymentsJob) { get order_path(order) }

    travel 11.seconds
    get order_path(order)
    perform_enqueued_jobs only: CheckPaymentsJob

    assert_requested check, times: 2
  end

  test 'SHOW should check a payment again when Espago did not answer the last check' do
    order = f.order(:create, user: @user)
    payment = f.payment(:create, order:, state: 'tds_redirected', espago_charge_id: 'pay_1')
    stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_1')
      .to_timeout
      .then.to_return(status: 200, body: { id: 'pay_1', state: 'executed' }.to_json)

    get order_path(order)
    perform_enqueued_jobs only: CheckPaymentsJob

    assert_equal 'tds_redirected', payment.reload.state

    get order_path(order)
    perform_enqueued_jobs only: CheckPaymentsJob

    assert_equal 'executed', payment.reload.state
  end
end
