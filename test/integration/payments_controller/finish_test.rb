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

    test 'SUCCESS should say that the customer has not finished paying while Espago waits for them' do
      payment = f.payment(:create, order: @order, espago_charge_id: 'pay_1')

      %w[new tds2_challenge tds_redirected dcc_decision blik_decision blik_redirected].each do |state|
        stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_1').to_return(status: 200, body: { id: 'pay_1', state: }.to_json)

        get success_payment_path(payment)

        assert_redirected_to order_path(@order)
        assert_equal "You haven't finished paying for this order.", flash[:alert], state
        assert_equal state, payment.reload.state
      end
    end

    test 'SUCCESS should say a payment is being processed while Espago works on it without the customer' do
      payment = f.payment(:create, order: @order, espago_charge_id: 'pay_1')
      stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_1')
        .to_return(status: 200, body: { id: 'pay_1', state: 'state_added_later' }.to_json)

      get success_payment_path(payment)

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

    test 'SUCCESS and REJECTED should not check a payment of another user' do
      payment = f.payment(:create, espago_charge_id: 'pay_1')
      check = stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_1')

      [success_payment_path(payment), rejected_payment_path(payment)].each do |path|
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

    test 'SUCCESS should learn from the charge what the customer paid with on the page of Espago' do
      { 'cc' => 'card', 'google_pay' => 'google_pay', 'apple_pay' => 'apple_pay', 'added_later' => nil }.each do |espago_name, payment_method|
        payment = f.payment(:create, order: f.order(:create, user: @user), espago_charge_id: 'pay_1', integration: 'secure_web_page')
        stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_1')
          .to_return(status: 200, body: { id: 'pay_1', state: 'executed', transaction_id: 'tr_1', payment_method: espago_name }.to_json)

        get success_payment_path(payment)

        assert_equal [payment_method], [payment.reload.payment_method]
      end
    end

    test 'SUCCESS should leave the payment method open until the customer pays, although Espago already names one' do
      payment = f.payment(:create, order: @order, espago_charge_id: 'pay_1', integration: 'secure_web_page')
      stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_1')
        .to_return(status: 200, body: { id: 'pay_1', state: 'new', payment_method: 'cc' }.to_json)

      get success_payment_path(payment)

      assert_nil payment.reload.payment_method
    end

    test 'SUCCESS should keep the payment method of a Saved Card, which Espago reports as a card' do
      payment = f.payment(:create, order: @order, espago_charge_id: 'pay_1', integration: 'saved_card', payment_method: 'saved_card')
      stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_1')
        .to_return(status: 200, body: { id: 'pay_1', state: 'executed', transaction_id: 'tr_1', payment_method: 'cc' }.to_json)

      get success_payment_path(payment)

      assert_equal 'saved_card', payment.reload.payment_method
    end

    test 'SUCCESS should count a payment whose charge was refunded as executed, and not take over the transaction of the refund' do
      settled = f.payment(:create, :settled, order: @order, espago_charge_id: 'pay_1', transaction_id: 'tr_1')
      unfinished = f.payment(:create, order: f.order(:create, user: @user), espago_charge_id: 'pay_1')
      stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_1')
        .to_return(status: 200, body: { id: 'pay_1', state: 'refunded', transaction_id: 'tr_refund' }.to_json)

      [settled, unfinished].each do |payment|
        get success_payment_path(payment)

        assert_equal 'executed', payment.reload.state
        assert_predicate payment, :settled?
        assert_equal 'refunded', payment.responses.sole.state
      end
      assert_equal ['tr_1', nil], [settled.transaction_id, unfinished.transaction_id]
    end

    test 'SUCCESS should not let an answer that arrives late undo a newer one' do
      [%w[executed tds_redirected], %w[executed rejected], %w[reversed executed]].each do |newer, late|
        payment = f.payment(:create, order: f.order(:create, user: @user), espago_charge_id: 'pay_1')
        stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_1').to_return do
          Payment.find(payment.id).update!(state: newer)
          { status: 200, body: { id: 'pay_1', state: late }.to_json }
        end

        get success_payment_path(payment)

        assert_equal newer, payment.reload.state
        assert_equal 'Payment successful!', flash[:notice]
      end
    end

    test 'SUCCESS should keep an order shipped when an answer from before the settlement arrives late' do
      payment = f.payment(:create, :executed, order: @order, espago_charge_id: 'pay_1')
      stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_1').to_return do
        Payment.find(payment.id).update!(settled_at: Time.current)
        { status: 200, body: { id: 'pay_1', state: 'executed', reversable: true }.to_json }
      end

      get success_payment_path(payment)

      assert_equal 'Shipped', @order.reload.state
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
