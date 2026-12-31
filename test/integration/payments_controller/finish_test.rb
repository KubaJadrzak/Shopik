# typed: strict
# frozen_string_literal: true

require 'test_helper'

module PaymentsControllerTest
  class FinishTest < ActionDispatch::IntegrationTest
    include Devise::Test::IntegrationHelpers

    setup do
      @user = f.user(:create) #: User
      @order = f.order(:create, user: @user) #: Order
      sign_in @user
    end

    test 'SUCCESS should check the payment and redirect its owner to the order' do
      payment = f.payment(:create, order: @order, espago_charge_id: 'pay_1')
      stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_1')
        .to_return(status: 200, body: { id: 'pay_1', state: 'executed' }.to_json)

      get success_payment_path(payment)

      assert_redirected_to order_path(@order)
      assert_equal 'Payment successful!', flash[:notice]
      assert_equal 'executed', payment.reload.state
    end

    test 'PENDING should check the payment and redirect its owner to the order' do
      payment = f.payment(:create, order: @order, espago_charge_id: 'pay_1')
      stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_1')
        .to_return(status: 200, body: { id: 'pay_1', state: 'tds_redirected' }.to_json)

      get pending_payment_path(payment)

      assert_redirected_to order_path(@order)
      assert_equal "You haven't finished paying for this order.", flash[:alert]
      assert_equal 'tds_redirected', payment.reload.state
    end

    test 'PENDING should say a payment is being processed while Espago works on it without the customer' do
      payment = f.payment(:create, order: @order, espago_charge_id: 'pay_1')
      stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_1')
        .to_return(status: 200, body: { id: 'pay_1', state: 'state_added_later' }.to_json)

      get pending_payment_path(payment)

      assert_equal 'Payment is being processed!', flash[:alert]
    end

    test 'REJECTED should check the payment and redirect its owner to the order' do
      payment = f.payment(:create, order: @order, espago_charge_id: 'pay_1')
      stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_1')
        .to_return(status: 200, body: { id: 'pay_1', state: 'rejected' }.to_json)

      get rejected_payment_path(payment)

      assert_redirected_to order_path(@order)
      assert_equal 'Payment rejected!', flash[:alert]
      assert_equal 'rejected', payment.reload.state
    end

    test 'SUCCESS, PENDING and REJECTED should not check a payment of another user' do
      payment = f.payment(:create, espago_charge_id: 'pay_1')
      check = stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_1')

      [success_payment_path(payment), pending_payment_path(payment), rejected_payment_path(payment)].each do |path|
        get path

        assert_redirected_to account_path
        assert_equal 'We are experiencing an issue with your payment!', flash[:alert]
      end
      assert_not_requested check
    end

    test 'SUCCESS should say what Espago says, whatever page the customer came back through' do
      payment = f.payment(:create, order: @order, espago_charge_id: 'pay_1')
      stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_1')
        .to_return(status: 200, body: { id: 'pay_1', state: 'rejected' }.to_json)

      get success_payment_path(payment)

      assert_equal 'Payment rejected!', flash[:alert]
    end

    test 'SUCCESS should keep a payment executed when Espago says its charge was refunded' do
      payment = f.payment(:create, :settled, order: @order, espago_charge_id: 'pay_1')
      stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_1')
        .to_return(status: 200, body: { id: 'pay_1', state: 'refunded' }.to_json)

      get success_payment_path(payment)

      assert_equal 'executed', payment.reload.state
      assert_equal 'refunded', payment.responses.sole.state
    end

    test 'SUCCESS should not change the state of the payment when the check fails' do
      payment = f.payment(:create, :executed, order: @order, espago_charge_id: 'pay_1')

      [404, 500].each do |status|
        stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_1').to_return(status:)

        get success_payment_path(payment)

        assert_equal 'executed', payment.reload.state
        assert_equal 'Preparing for Shipment', @order.reload.state
      end
    end
  end
end
