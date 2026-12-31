# frozen_string_literal: true
# typed: strict

require 'test_helper'

class ReturnsControllerTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    @user = f.user(:create) #: User
    @order = f.order(:create, user: @user, total_price: 14.00) #: Order
    @hat = @order.order_items.sole #: OrderItem
    @socks = f.order_item(:create, order: @order, price: 4.00) #: OrderItem
    sign_in @user
  end

  test 'NEW should list the items of a delivered order that can still be returned' do
    f.payment(:create, :settled, order: @order, espago_charge_id: 'pay_1')
    f.order_return(:create, order: @order, order_items: [@socks], refund_state: 'executed')

    get new_order_return_path(@order)

    assert_response :success
    assert_select 'input[type=checkbox][name=?]', 'order_item_ids[]', count: 1
    assert_select 'input[type=checkbox][value=?]', @hat.id.to_s, count: 1
  end

  test 'CREATE should refund the returned items and leave the payment executed' do
    payment = f.payment(:create, :settled, order: @order, espago_charge_id: 'pay_a29zMWhroJ8j9BZv')

    VCR.use_cassette('CREATE should refund the returned items') do
      post order_returns_path(@order), params: { order_item_ids: [@socks.id] }
    end
    order_return = @order.returns.sole

    assert_redirected_to order_path(@order)
    assert_equal 'Refund successful! Your money is on its way back.', flash[:notice]
    assert_requested(:post, 'https://sandbox.espago.com/api/charges/pay_a29zMWhroJ8j9BZv/refund', times: 1) do |req|
      assert_equal({ 'amount' => '4.00', 'external_id' => order_return.public_id }, JSON.parse(req.body))
    end
    assert_equal 'executed', order_return.refund_state
    assert_equal 'rfd_tr_a34RmYSiE', order_return.espago_refund_id
    assert_equal BigDecimal('4.00'), order_return.amount
    assert_equal [@socks], order_return.order_items
    assert_equal 'executed', payment.reload.state
    assert_equal 'Partially Returned', @order.reload.state

    request = payment.requests.refund_charge.sole
    assert_equal 'api/charges/pay_a29zMWhroJ8j9BZv/refund', request.path
    assert_equal 'refunded', request.response&.state
  end

  test 'CREATE should refund the prices of all chosen items together' do
    f.payment(:create, :settled, order: @order, espago_charge_id: 'pay_1')
    stub_request(:post, 'https://sandbox.espago.com/api/charges/pay_1/refund')
      .to_return(status: 201, body: { id: 'pay_1', state: 'refunded', last_refund: { id: 'rfd_1', state: 'executed' } }.to_json)

    post order_returns_path(@order), params: { order_item_ids: [@hat.id, @socks.id] }

    assert_requested(:post, 'https://sandbox.espago.com/api/charges/pay_1/refund', times: 1) do |req|
      assert_equal '14.00', JSON.parse(req.body)['amount']
    end
    assert_equal BigDecimal('14.00'), @order.returns.sole.amount
  end

  test 'CREATE should make the order Returned once every item is returned' do
    f.payment(:create, :settled, order: @order, espago_charge_id: 'pay_1')
    f.order_return(:create, order: @order, order_items: [@socks], refund_state: 'executed')
    stub_request(:post, 'https://sandbox.espago.com/api/charges/pay_1/refund')
      .to_return(status: 201, body: { id: 'pay_1', state: 'refunded', last_refund: { id: 'rfd_1', state: 'executed' } }.to_json)

    post order_returns_path(@order), params: { order_item_ids: [@hat.id] }

    assert_equal 'Returned', @order.reload.state
    assert_not_predicate @order, :returnable?
  end

  test 'CREATE should free the items when the refund fails' do
    f.payment(:create, :settled, order: @order, espago_charge_id: 'pay_1')

    %w[rejected failed].each do |state|
      stub_request(:post, 'https://sandbox.espago.com/api/charges/pay_1/refund')
        .to_return(status: 201, body: { id: 'pay_1', state: 'executed', last_refund: { id: 'rfd_1', state: } }.to_json)

      post order_returns_path(@order), params: { order_item_ids: [@hat.id] }

      assert_equal "We couldn't refund your items. Please try again!", flash[:alert], state
      assert_equal state, @order.returns.reload.first&.refund_state
      assert_equal 'Delivered', @order.reload.state, state
      assert_includes @order.returnable_items, @hat, state
    end
  end

  test 'CREATE should refuse a refund Espago processed nothing of' do
    f.payment(:create, :settled, order: @order, espago_charge_id: 'pay_1')
    stub_request(:post, 'https://sandbox.espago.com/api/charges/pay_1/refund').to_return(status: 422)

    post order_returns_path(@order), params: { order_item_ids: [@hat.id] }

    assert_equal "We couldn't refund your items. Please try again!", flash[:alert]
    assert_equal 'refused', @order.returns.sole.refund_state
    assert_includes @order.reload.returnable_items, @hat
  end

  test 'CREATE should keep the items while Espago did not answer the refund' do
    f.payment(:create, :settled, order: @order, espago_charge_id: 'pay_1')
    stub_request(:post, 'https://sandbox.espago.com/api/charges/pay_1/refund').to_timeout

    post order_returns_path(@order), params: { order_item_ids: [@hat.id] }

    assert_equal 'We are experiencing an issue with your refund!', flash[:alert]
    assert_equal 'unconfirmed', @order.returns.sole.refund_state
    assert_equal [@socks], @order.reload.returnable_items
  end

  test 'CREATE should keep a refund that was found before the request for it timed out' do
    f.payment(:create, :settled, order: @order, espago_charge_id: 'pay_1')
    stub_request(:get, %r{/api/charges/pay_1/refunds/external_id/ret_}).to_return(status: 200, body: { id: 'rfd_1', state: 'executed' }.to_json)
    stub_request(:post, 'https://sandbox.espago.com/api/charges/pay_1/refund').to_return do
      CheckPaymentsAndRefundsJob.perform_now
      raise Net::ReadTimeout
    end

    post order_returns_path(@order), params: { order_item_ids: [@hat.id] }

    assert_equal 'Refund successful! Your money is on its way back.', flash[:notice]
    assert_equal 'executed', @order.returns.sole.refund_state
  end

  test 'CREATE should not return an item that is already being returned' do
    f.payment(:create, :settled, order: @order, espago_charge_id: 'pay_1')
    f.order_return(:create, order: @order, order_items: [@hat], refund_state: 'unconfirmed')
    refund = stub_request(:post, 'https://sandbox.espago.com/api/charges/pay_1/refund')

    post order_returns_path(@order), params: { order_item_ids: [@hat.id] }

    assert_redirected_to new_order_return_path(@order)
    assert_equal 'Choose the items you want to return.', flash[:alert]
    assert_equal 1, @order.returns.count
    assert_not_requested refund
  end

  test 'CREATE should not return an item of another order' do
    f.payment(:create, :settled, order: @order, espago_charge_id: 'pay_1')
    other_item = f.order(:create).order_items.sole
    refund = stub_request(:post, 'https://sandbox.espago.com/api/charges/pay_1/refund')

    post order_returns_path(@order), params: { order_item_ids: [other_item.id] }

    assert_redirected_to new_order_return_path(@order)
    assert_equal 'Choose the items you want to return.', flash[:alert]
    assert_equal 0, Return.count
    assert_not_requested refund
  end

  test 'CREATE should ask for items when none is chosen' do
    f.payment(:create, :settled, order: @order, espago_charge_id: 'pay_1')

    post order_returns_path(@order)

    assert_redirected_to new_order_return_path(@order)
    assert_equal 'Choose the items you want to return.', flash[:alert]
    assert_equal 0, @order.returns.count
  end

  test 'NEW and CREATE should not return items before the order is delivered' do
    f.payment(:create, :executed, order: @order, espago_charge_id: 'pay_1', settled_at: Time.current)

    get new_order_return_path(@order)

    assert_redirected_to account_path
    assert_equal 'We are experiencing an issue with your Order!', flash[:alert]

    post order_returns_path(@order), params: { order_item_ids: [@hat.id] }

    assert_redirected_to account_path
    assert_equal 'We are experiencing an issue with your Order!', flash[:alert]
    assert_equal 0, @order.returns.count
  end

  test 'NEW and CREATE should not return items after the return period' do
    settled_at = (Order::DELIVERY_TIME + Order::RETURN_PERIOD + 1.second).ago
    f.payment(:create, :executed, order: @order, espago_charge_id: 'pay_1', settled_at:)

    get new_order_return_path(@order)

    assert_redirected_to account_path
    assert_equal 'We are experiencing an issue with your Order!', flash[:alert]

    post order_returns_path(@order), params: { order_item_ids: [@hat.id] }

    assert_redirected_to account_path
    assert_equal 'We are experiencing an issue with your Order!', flash[:alert]
    assert_equal 0, @order.returns.count
  end

  test 'NEW and CREATE should not return items of an order of another user' do
    order = f.order(:create)
    f.payment(:create, :settled, order:, espago_charge_id: 'pay_1')

    get new_order_return_path(order)

    assert_redirected_to account_path
    assert_equal 'We are experiencing an issue with your Order!', flash[:alert]

    post order_returns_path(order), params: { order_item_ids: order.order_items.map(&:id) }

    assert_redirected_to account_path
    assert_equal 'We are experiencing an issue with your Order!', flash[:alert]
    assert_equal 0, order.returns.count
  end

  test 'NEW should redirect to sign in when signed out' do
    sign_out @user

    get new_order_return_path(@order)

    assert_redirected_to new_user_session_path
  end
end
