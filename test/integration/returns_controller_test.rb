# frozen_string_literal: true
# typed: strict

require 'test_helper'
require 'vcr'

class ReturnsControllerTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    sign_in user
  end

  test 'NEW should list the items of a delivered order that can still be returned' do
    hat, socks = items
    f.payment(:create, :settled, order:, espago_charge_id: 'pay_1')
    order.returns.create!(amount: 4.00, state: 'executed', order_items: [socks])

    get new_order_return_path(order)

    assert_response :success
    assert_select 'input[type=checkbox][name=?]', 'order_item_ids[]', count: 1
    assert_select 'input[type=checkbox][value=?]', hat.id.to_s, count: 1
  end

  test 'CREATE should refund the returned items and leave the payment executed' do
    _, socks = items
    payment = f.payment(:create, :settled, order:, espago_charge_id: 'pay_a29zMWhroJ8j9BZv')

    VCR.use_cassette('CREATE should refund the returned items') do
      post order_returns_path(order), params: { order_item_ids: [socks.id] }
    end
    order_return = order.returns.sole

    assert_redirected_to order_path(order)
    assert_equal 'Return successful! Your money is on its way back.', flash[:notice]
    assert_requested(:post, 'https://sandbox.espago.com/api/charges/pay_a29zMWhroJ8j9BZv/refund', times: 1) do |req|
      assert_equal({ 'amount' => '4.00', 'external_id' => order_return.public_id }, JSON.parse(req.body))
    end
    assert_equal 'executed', order_return.state
    assert_equal 'rfd_tr_a34RmYSiE', order_return.espago_refund_id
    assert_equal BigDecimal('4.00'), order_return.amount
    assert_equal [socks], order_return.order_items
    assert_equal 'executed', payment.reload.state
    assert_equal 'Partially Returned', order.reload.state

    request = payment.requests.refund_charge.sole
    assert_equal 'api/charges/pay_a29zMWhroJ8j9BZv/refund', request.path
    assert_equal 'refunded', request.response&.state
  end

  test 'CREATE should make the order Returned once every item is returned' do
    hat, socks = items
    f.payment(:create, :settled, order:, espago_charge_id: 'pay_1')
    order.returns.create!(amount: 4.00, state: 'executed', order_items: [socks])
    stub_refund.to_return(refund(state: 'executed'))

    post order_returns_path(order), params: { order_item_ids: [hat.id] }

    assert_equal 'Returned', order.reload.state
    assert_not_predicate order, :returnable?
  end

  test 'CREATE should free the items of a rejected return' do
    hat, = items
    f.payment(:create, :settled, order:, espago_charge_id: 'pay_1')
    stub_refund.to_return(refund(state: 'rejected'))

    post order_returns_path(order), params: { order_item_ids: [hat.id] }

    assert_equal 'Return rejected!', flash[:alert]
    assert_equal 'rejected', order.returns.sole.state
    assert_equal 'Delivered', order.reload.state
    assert_includes order.returnable_items, hat
  end

  test 'CREATE should refuse a return Espago processed nothing of' do
    hat, = items
    f.payment(:create, :settled, order:, espago_charge_id: 'pay_1')
    stub_refund.to_return(status: 422)

    post order_returns_path(order), params: { order_item_ids: [hat.id] }

    assert_equal "We couldn't start your return. Please try again!", flash[:alert]
    assert_equal 'refused', order.returns.sole.state
    assert_includes order.reload.returnable_items, hat
  end

  test 'CREATE should keep the items of a return Espago did not answer' do
    hat, socks = items
    f.payment(:create, :settled, order:, espago_charge_id: 'pay_1')
    stub_refund.to_timeout

    post order_returns_path(order), params: { order_item_ids: [hat.id] }

    assert_equal 'We are experiencing an issue with your return!', flash[:alert]
    assert_equal 'unconfirmed', order.returns.sole.state
    assert_equal [socks], order.reload.returnable_items
  end

  test 'CREATE should not return an item that is already being returned' do
    hat, = items
    f.payment(:create, :settled, order:, espago_charge_id: 'pay_1')
    order.returns.create!(amount: 6.00, state: 'unconfirmed', order_items: [hat])
    refund = stub_refund

    post order_returns_path(order), params: { order_item_ids: [hat.id] }

    assert_redirected_to new_order_return_path(order)
    assert_equal 'Choose the items you want to return.', flash[:alert]
    assert_equal 1, order.returns.count
    assert_not_requested refund
  end

  test 'CREATE should ask for items when none is chosen' do
    items
    f.payment(:create, :settled, order:, espago_charge_id: 'pay_1')

    post order_returns_path(order)

    assert_redirected_to new_order_return_path(order)
    assert_equal 0, order.returns.count
  end

  test 'NEW and CREATE should not return items before the order is delivered or after the return period' do
    hat, = items
    shipped_at = Time.current
    f.payment(:create, :executed, order:, espago_charge_id: 'pay_1', settled_at: shipped_at)

    assert_no_return(hat)

    travel_to(shipped_at + Order::DELIVERY_TIME + Order::RETURN_PERIOD + 1.second) { assert_no_return(hat) }
  end

  test 'NEW and CREATE should not return items of an order of another user' do
    order = f.order(:create)
    f.payment(:create, :settled, order:, espago_charge_id: 'pay_1')

    get new_order_return_path(order)
    assert_order_error

    post order_returns_path(order), params: { order_item_ids: order.order_items.map(&:id) }
    assert_order_error
  end

  private

  #: (OrderItem) -> void
  def assert_no_return(order_item)
    get new_order_return_path(order)
    assert_order_error

    post order_returns_path(order), params: { order_item_ids: [order_item.id] }
    assert_order_error
    assert_equal 0, order.returns.count
  end

  #: -> void
  def assert_order_error
    assert_redirected_to account_path
    assert_equal 'We are experiencing an issue with your Order!', flash[:alert]
  end

  #: -> [OrderItem, OrderItem]
  def items
    hat = order.order_items.sole
    hat.update!(price: 6.00)
    socks = order.order_items.create!(product: f.product(:create, title: 'Socks', price: 4.00), price: 4.00)
    [hat, socks]
  end

  #: (state: String) -> Hash[Symbol, untyped]
  def refund(state:)
    { status: 201, body: { id: 'pay_1', state: 'refunded', last_refund: { id: 'rfd_1', state: } }.to_json }
  end

  #: -> WebMock::RequestStub
  def stub_refund
    stub_request(:post, 'https://sandbox.espago.com/api/charges/pay_1/refund')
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
