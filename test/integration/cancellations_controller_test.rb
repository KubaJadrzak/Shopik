# frozen_string_literal: true
# typed: strict

require 'test_helper'

class CancellationsControllerTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    @user = f.user(:create) #: User
    @order = f.order(:create, user: @user) #: Order
    sign_in @user
  end

  test 'CREATE should reverse the payment of an order that has not shipped' do
    payment = f.payment(:create, :executed, espago_charge_id: 'pay_a34umN5BSYK2nMN-', order: @order)

    VCR.use_cassette('CREATE should reverse the payment of an order that has not shipped') do
      post order_cancellation_path(@order)
    end

    assert_redirected_to order_path(@order)
    assert_equal 'Cancellation successful!', flash[:notice]
    assert_equal 'reversed', payment.reload.state
    assert_equal 'Cancelled', @order.reload.state
    assert_equal %w[check_charge reverse_charge], payment.requests.map(&:action)

    request = payment.requests.reverse_charge.sole
    assert_equal 'delete', request.http_method
    assert_equal 'api/charges/pay_a34umN5BSYK2nMN-', request.path
    assert_nil request.raw_body
    assert_equal 'reversed', request.response&.state
  end

  test 'CREATE should not reverse a payment Espago has settled, because the order has shipped' do
    f.payment(:create, :executed, order: @order, espago_charge_id: 'pay_1')
    stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_1')
      .to_return(status: 200, body: { id: 'pay_1', state: 'executed' }.to_json)

    post order_cancellation_path(@order)

    assert_redirected_to order_path(@order)
    assert_equal 'Your order has already shipped, so it can no longer be cancelled.', flash[:alert]
    assert_not_requested :delete, 'https://sandbox.espago.com/api/charges/pay_1'
    assert_equal 'Shipped', @order.reload.state
  end

  test 'CREATE should find the order shipped when Espago settles the charge just before the reversal' do
    f.payment(:create, :executed, order: @order, espago_charge_id: 'pay_1')
    stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_1')
      .to_return(status: 200, body: { id: 'pay_1', state: 'executed', reversable: true }.to_json)
      .then.to_return(status: 200, body: { id: 'pay_1', state: 'executed' }.to_json)
    stub_request(:delete, 'https://sandbox.espago.com/api/charges/pay_1').to_return(status: 422)

    post order_cancellation_path(@order)

    assert_equal 'Your order has already shipped, so it can no longer be cancelled.', flash[:alert]
    assert_equal 'Shipped', @order.reload.state
  end

  test 'CREATE should say when Espago rejects the reversal' do
    payment = f.payment(:create, :executed, order: @order, espago_charge_id: 'pay_1')
    stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_1')
      .to_return(status: 200, body: { id: 'pay_1', state: 'executed', reversable: true }.to_json)
    stub_request(:delete, 'https://sandbox.espago.com/api/charges/pay_1').to_return(status: 422)

    post order_cancellation_path(@order)

    assert_equal 'Cancellation rejected!', flash[:alert]
    assert_equal 'executed', payment.reload.state
    assert_equal 'Preparing for Shipment', @order.reload.state
  end

  test 'CREATE should leave the payment executed when Espago does not answer the reversal' do
    payment = f.payment(:create, :executed, order: @order, espago_charge_id: 'pay_1')
    stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_1')
      .to_return(status: 200, body: { id: 'pay_1', state: 'executed', reversable: true }.to_json)
    stub_request(:delete, 'https://sandbox.espago.com/api/charges/pay_1').to_timeout

    post order_cancellation_path(@order)

    assert_redirected_to order_path(@order)
    assert_equal 'We are experiencing an issue with your cancellation!', flash[:alert]
    assert_equal 'executed', payment.reload.state
    assert_equal %w[check_charge reverse_charge check_charge], payment.requests.map(&:action)
  end

  test 'CREATE should notice a reversal that went through without an answer' do
    payment = f.payment(:create, :executed, order: @order, espago_charge_id: 'pay_1')
    stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_1')
      .to_return(status: 200, body: { id: 'pay_1', state: 'executed', reversable: true }.to_json)
      .then.to_return(status: 200, body: { id: 'pay_1', state: 'reversed' }.to_json)
    stub_request(:delete, 'https://sandbox.espago.com/api/charges/pay_1').to_timeout

    post order_cancellation_path(@order)

    assert_equal 'Cancellation successful!', flash[:notice]
    assert_equal 'reversed', payment.reload.state
  end

  test 'CREATE should discard the charge of an unpaid order before cancelling it' do
    payment = f.payment(:create, order: @order, state: 'tds_redirected', espago_charge_id: 'pay_1')
    discard = stub_request(:post, 'https://sandbox.espago.com/api/charges/pay_1/discard')
              .to_return(status: 200, body: { id: 'pay_1', state: 'discarded' }.to_json)

    post order_cancellation_path(@order)

    assert_redirected_to order_path(@order)
    assert_equal 'Cancellation successful!', flash[:notice]
    assert_requested discard
    assert_equal 'discarded', payment.reload.state
    assert_equal 'Cancelled', @order.reload.state
    assert_not_nil @order.cancelled_at
    assert_not_predicate @order, :accepts_payment?
  end

  test 'CREATE should cancel an order without payments without asking Espago' do
    post order_cancellation_path(@order)

    assert_equal 'Cancellation successful!', flash[:notice]
    assert_equal 'Cancelled', @order.reload.state
  end

  test 'CREATE should not cancel an order while its payment cannot be discarded' do
    payment = f.payment(:create, order: @order, state: 'tds_redirected', espago_charge_id: 'pay_1')
    stub_request(:post, 'https://sandbox.espago.com/api/charges/pay_1/discard').to_return(status: 422)
    stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_1')
      .to_return(status: 200, body: { id: 'pay_1', state: 'tds_redirected' }.to_json)

    post order_cancellation_path(@order)

    assert_equal 'Your payment is not finished yet. Please try again in a few minutes!', flash[:alert]
    assert_equal 'tds_redirected', payment.reload.state
    assert_nil @order.reload.cancelled_at
  end

  test 'CREATE should reverse a payment that goes through before its charge can be discarded' do
    payment = f.payment(:create, order: @order, state: 'tds_redirected', espago_charge_id: 'pay_1')
    stub_request(:post, 'https://sandbox.espago.com/api/charges/pay_1/discard').to_return(status: 422)
    stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_1')
      .to_return(status: 200, body: { id: 'pay_1', state: 'executed', reversable: true }.to_json)
    stub_request(:delete, 'https://sandbox.espago.com/api/charges/pay_1')
      .to_return(status: 200, body: { id: 'pay_1', state: 'reversed' }.to_json)

    post order_cancellation_path(@order)

    assert_equal 'Cancellation successful!', flash[:notice]
    assert_equal 'reversed', payment.reload.state
    assert_equal 'Cancelled', @order.reload.state
  end

  test 'CREATE should not cancel an order that the customer starts to pay for in the meantime' do
    f.payment(:create, order: @order, state: 'tds_redirected', espago_charge_id: 'pay_1')
    stub_request(:post, 'https://sandbox.espago.com/api/charges/pay_1/discard').to_return do
      f.payment(:create, order: @order, state: 'new')
      { status: 200, body: { id: 'pay_1', state: 'discarded' }.to_json }
    end

    post order_cancellation_path(@order)

    assert_equal 'Your payment is not finished yet. Please try again in a few minutes!', flash[:alert]
    assert_equal 'Payment in Progress', @order.reload.state
  end

  test 'CREATE should say that an order is cancelled when another request cancels it in the meantime' do
    f.payment(:create, order: @order, state: 'tds_redirected', espago_charge_id: 'pay_1')
    stub_request(:post, 'https://sandbox.espago.com/api/charges/pay_1/discard').to_return do
      Order.where(id: @order.id).update_all(cancelled_at: 1.minute.ago)
      { status: 200, body: { id: 'pay_1', state: 'discarded' }.to_json }
    end

    post order_cancellation_path(@order)

    assert_equal 'Cancellation successful!', flash[:notice]
    assert_equal 'Cancelled', @order.reload.state
  end

  test 'CREATE should not cancel an order that is cancelled, shipped or returned' do
    cancelled = f.order(:create, user: @user, cancelled_at: Time.current)
    shipped = f.order(:create, user: @user)
    f.payment(:create, :settled, order: shipped)
    returned = f.order(:create, user: @user)
    f.payment(:create, order: returned, state: 'refunded')

    [cancelled, shipped, returned].each do |order|
      post order_cancellation_path(order)

      assert_redirected_to account_path
      assert_equal 'We are experiencing an issue with your Order!', flash[:alert]
    end
  end

  test 'CREATE should not cancel an order of another user' do
    order = f.order(:create)

    post order_cancellation_path(order)

    assert_redirected_to account_path
    assert_equal 'We are experiencing an issue with your Order!', flash[:alert]
    assert_nil order.reload.cancelled_at
  end

  test 'CREATE should redirect to sign in when signed out' do
    sign_out @user

    post order_cancellation_path(@order)

    assert_redirected_to new_user_session_path
  end
end
