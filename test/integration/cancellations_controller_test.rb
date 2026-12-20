# frozen_string_literal: true
# typed: strict

require 'test_helper'
require 'vcr'

class CancellationsControllerTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    sign_in user
  end

  test 'CREATE should reverse the payment of an order that has not shipped' do
    payment = f.payment(:create, :executed, espago_charge_id: 'pay_a34umN5BSYK2nMN-', order:)

    VCR.use_cassette('CREATE should reverse the payment of an order that has not shipped') do
      post order_cancellation_path(order)
    end

    assert_redirected_to order_path(order)
    assert_equal 'Cancellation successful!', flash[:notice]
    assert_equal 'reversed', payment.reload.state
    assert_equal 'Cancelled', order.reload.state
    assert_equal %w[check_charge reverse_charge], payment.requests.map(&:action)

    request = payment.requests.reverse_charge.sole
    assert_equal 'delete', request.http_method
    assert_equal 'api/charges/pay_a34umN5BSYK2nMN-', request.path
    assert_nil request.raw_body
    assert_equal 'reversed', request.response&.state
  end

  test 'CREATE should not reverse a payment Espago has settled, because the order has shipped' do
    f.payment(:create, :executed, order:, espago_charge_id: 'pay_1')
    stub_check.to_return(charge(state: 'executed'))

    post order_cancellation_path(order)

    assert_redirected_to order_path(order)
    assert_equal 'Your order has already shipped, so it can no longer be cancelled.', flash[:alert]
    assert_not_requested :delete, 'https://sandbox.espago.com/api/charges/pay_1'
    assert_equal 'Shipped', order.reload.state
  end

  test 'CREATE should find the order shipped when Espago settles the charge just before the reversal' do
    f.payment(:create, :executed, order:, espago_charge_id: 'pay_1')
    stub_check.to_return(charge(state: 'executed', reversable: true)).then.to_return(charge(state: 'executed'))
    stub_reverse.to_return(status: 422)

    post order_cancellation_path(order)

    assert_equal 'Your order has already shipped, so it can no longer be cancelled.', flash[:alert]
    assert_equal 'Shipped', order.reload.state
  end

  test 'CREATE should say when Espago rejects the reversal' do
    payment = f.payment(:create, :executed, order:, espago_charge_id: 'pay_1')
    stub_check.to_return(charge(state: 'executed', reversable: true))
    stub_reverse.to_return(status: 422)

    post order_cancellation_path(order)

    assert_equal 'Cancellation rejected!', flash[:alert]
    assert_equal 'executed', payment.reload.state
    assert_equal 'Preparing for Shipment', order.reload.state
  end

  test 'CREATE should leave the payment executed when Espago does not answer the reversal' do
    payment = f.payment(:create, :executed, order:, espago_charge_id: 'pay_1')
    stub_check.to_return(charge(state: 'executed', reversable: true))
    stub_reverse.to_timeout

    post order_cancellation_path(order)

    assert_redirected_to order_path(order)
    assert_equal 'We are experiencing an issue with your cancellation!', flash[:alert]
    assert_equal 'executed', payment.reload.state
    assert_equal %w[check_charge reverse_charge check_charge], payment.requests.map(&:action)
  end

  test 'CREATE should notice a reversal that went through without an answer' do
    payment = f.payment(:create, :executed, order:, espago_charge_id: 'pay_1')
    stub_check.to_return(charge(state: 'executed', reversable: true)).then.to_return(charge(state: 'reversed'))
    stub_reverse.to_timeout

    post order_cancellation_path(order)

    assert_equal 'Cancellation successful!', flash[:notice]
    assert_equal 'reversed', payment.reload.state
  end

  test 'CREATE should discard the charge of an unpaid order before cancelling it' do
    payment = f.payment(:create, order:, state: 'tds_redirected', espago_charge_id: 'pay_1')
    discard = stub_discard.to_return(charge(state: 'discarded'))

    post order_cancellation_path(order)

    assert_redirected_to order_path(order)
    assert_equal 'Cancellation successful!', flash[:notice]
    assert_requested discard
    assert_equal 'discarded', payment.reload.state
    assert_equal 'Cancelled', order.reload.state
    assert_not_nil order.cancelled_at
    assert_not_predicate order, :payable?
  end

  test 'CREATE should cancel an order without payments without asking Espago' do
    post order_cancellation_path(order)

    assert_equal 'Cancellation successful!', flash[:notice]
    assert_equal 'Cancelled', order.reload.state
  end

  test 'CREATE should not cancel an order while its payment cannot be discarded' do
    payment = f.payment(:create, order:, state: 'tds_redirected', espago_charge_id: 'pay_1')
    stub_discard.to_return(status: 422)
    stub_check.to_return(charge(state: 'tds_redirected'))

    post order_cancellation_path(order)

    assert_equal 'Your payment is still being processed. Please try again in a few minutes!', flash[:alert]
    assert_equal 'tds_redirected', payment.reload.state
    assert_nil order.reload.cancelled_at
  end

  test 'CREATE should not cancel an order that is cancelled, shipped or returned' do
    cancelled = f.order(:create, user:, cancelled_at: Time.current)
    shipped = f.payment(:create, :settled, order: f.order(:create, user:)).order #: as !nil
    returned = f.payment(:create, order: f.order(:create, user:), state: 'refunded').order #: as !nil

    [cancelled, shipped, returned].each do |order|
      post order_cancellation_path(order)

      assert_order_error
    end
  end

  test 'CREATE should not cancel an order of another user' do
    order = f.order(:create)

    post order_cancellation_path(order)

    assert_order_error
    assert_nil order.reload.cancelled_at
  end

  private

  #: -> void
  def assert_order_error
    assert_redirected_to account_path
    assert_equal 'We are experiencing an issue with your Order!', flash[:alert]
  end

  #: (state: String, ?reversable: bool?) -> Hash[Symbol, untyped]
  def charge(state:, reversable: nil)
    { status: 200, body: { id: 'pay_1', state:, reversable: }.compact.to_json }
  end

  #: -> WebMock::RequestStub
  def stub_check
    stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_1')
  end

  #: -> WebMock::RequestStub
  def stub_reverse
    stub_request(:delete, 'https://sandbox.espago.com/api/charges/pay_1')
  end

  #: -> WebMock::RequestStub
  def stub_discard
    stub_request(:post, 'https://sandbox.espago.com/api/charges/pay_1/discard')
  end

  #: -> User
  def user
    @user ||= f.user(:create) #: User?
  end

  #: -> Order
  def order
    @order ||= f.order(:create, user:) #: Order?
  end
end
