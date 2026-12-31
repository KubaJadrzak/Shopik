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

    test 'FINISH should check the payment and redirect its owner to the order' do
      payment = f.payment(:create, order: @order, espago_charge_id: 'pay_1')
      stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_1')
        .to_return(status: 200, body: { id: 'pay_1', state: 'executed' }.to_json)

      get finish_payment_path(payment)

      assert_redirected_to order_path(@order)
      assert_equal 'Payment successful!', flash[:notice]
      assert_equal 'executed', payment.reload.state
    end

    test 'FINISH should say that the customer has not finished paying while Espago waits for them' do
      payment = f.payment(:create, order: @order, espago_charge_id: 'pay_1')

      %w[new tds2_challenge tds_redirected dcc_decision blik_decision blik_redirected].each do |state|
        stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_1').to_return(status: 200, body: { id: 'pay_1', state: }.to_json)

        get finish_payment_path(payment)

        assert_redirected_to order_path(@order)
        assert_equal "You haven't finished paying for this order.", flash[:alert], state
        assert_equal state, payment.reload.state
      end
    end

    test 'FINISH should say that a payment is being processed when Shopik does not know its state' do
      payment = f.payment(:create, order: @order, espago_charge_id: 'pay_1')
      stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_1')
        .to_return(status: 200, body: { id: 'pay_1', state: 'state_added_later' }.to_json)

      get finish_payment_path(payment)

      assert_equal 'Payment is being processed!', flash[:alert]
    end

    test 'FINISH should say that the payment was rejected' do
      payment = f.payment(:create, order: @order, espago_charge_id: 'pay_1')
      stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_1')
        .to_return(status: 200, body: { id: 'pay_1', state: 'rejected' }.to_json)

      get finish_payment_path(payment)

      assert_redirected_to order_path(@order)
      assert_equal 'Payment rejected!', flash[:alert]
      assert_equal 'rejected', payment.reload.state
    end

    test 'FINISH should save why the charge was rejected, its transaction and its card' do
      payment = f.payment(:create, order: @order, espago_charge_id: 'pay_1')
      charge = {
        id:                   'pay_1',
        state:                'rejected',
        reject_reason:        'Insufficient funds',
        issuer_response_code: '51',
        behaviour:            'soft',
        transaction_id:       'tr_1',
        card:                 { card_identifier: 'cid_1' },
      }
      stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_1').to_return(status: 200, body: charge.to_json)

      get finish_payment_path(payment)

      payment.reload
      assert_equal 'Insufficient funds', payment.reject_reason
      assert_equal '51', payment.issuer_response_code
      assert_equal 'soft', payment.behaviour
      assert_equal 'tr_1', payment.transaction_id
      assert_equal 'cid_1', payment.card_identifier
    end

    test 'FINISH should not check a payment of another user' do
      payment = f.payment(:create, espago_charge_id: 'pay_1')
      check = stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_1')

      get finish_payment_path(payment)

      assert_redirected_to account_path
      assert_equal 'We are experiencing an issue with your payment!', flash[:alert]
      assert_not_requested check
    end

    test 'FINISH should learn from the charge what the customer paid with on the page of Espago' do
      { 'cc' => 'card', 'google_pay' => 'google_pay', 'apple_pay' => 'apple_pay', 'added_later' => nil }.each do |espago_name, payment_method|
        payment = f.payment(:create, order: f.order(:create, user: @user), espago_charge_id: 'pay_1', integration: 'secure_web_page')
        stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_1')
          .to_return(status: 200, body: { id: 'pay_1', state: 'executed', transaction_id: 'tr_1', payment_method: espago_name }.to_json)

        get finish_payment_path(payment)

        assert_equal [payment_method], [payment.reload.payment_method]
      end
    end

    test 'FINISH should leave the payment method open until the customer pays, although Espago already names one' do
      payment = f.payment(:create, order: @order, espago_charge_id: 'pay_1', integration: 'secure_web_page')
      stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_1')
        .to_return(status: 200, body: { id: 'pay_1', state: 'new', payment_method: 'cc' }.to_json)

      get finish_payment_path(payment)

      assert_nil payment.reload.payment_method
    end

    test 'FINISH should keep the payment method of a Saved Card, which Espago reports as a card' do
      payment = f.payment(:create, order: @order, espago_charge_id: 'pay_1', integration: 'saved_card', payment_method: 'saved_card')
      stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_1')
        .to_return(status: 200, body: { id: 'pay_1', state: 'executed', transaction_id: 'tr_1', payment_method: 'cc' }.to_json)

      get finish_payment_path(payment)

      assert_equal 'saved_card', payment.reload.payment_method
    end

    test 'FINISH should count a payment whose charge was refunded as executed, and not take over the transaction of the refund' do
      settled = f.payment(:create, :settled, order: @order, espago_charge_id: 'pay_1', transaction_id: 'tr_1')
      unfinished = f.payment(:create, order: f.order(:create, user: @user), espago_charge_id: 'pay_1')
      stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_1')
        .to_return(status: 200, body: { id: 'pay_1', state: 'refunded', transaction_id: 'tr_refund' }.to_json)

      [settled, unfinished].each do |payment|
        get finish_payment_path(payment)

        assert_equal 'executed', payment.reload.state
        assert_predicate payment, :settled?
        assert_equal 'refunded', payment.responses.sole.state
      end
      assert_equal ['tr_1', nil], [settled.transaction_id, unfinished.transaction_id]
    end

    test 'FINISH should not let an answer that arrives late undo a newer one' do
      [%w[executed tds_redirected], %w[executed rejected], %w[reversed executed]].each do |newer, late|
        payment = f.payment(:create, order: f.order(:create, user: @user), espago_charge_id: 'pay_1')
        stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_1').to_return do
          Payment.find(payment.id).update!(state: newer)
          { status: 200, body: { id: 'pay_1', state: late }.to_json }
        end

        get finish_payment_path(payment)

        assert_equal newer, payment.reload.state
        assert_equal 'Payment successful!', flash[:notice]
      end
    end

    test 'FINISH should count only an executed charge as settled, although a new one carries no reversable either' do
      payment = f.payment(:create, order: @order, espago_charge_id: 'pay_1')
      stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_1')
        .to_return(status: 200, body: { id: 'pay_1', state: 'new' }.to_json)
        .then.to_return(status: 200, body: { id: 'pay_1', state: 'executed', reversable: true }.to_json)

      2.times { get finish_payment_path(payment) }

      assert_equal 'Preparing for Shipment', @order.reload.state
    end

    test 'FINISH should keep a delivered order delivered when its payment is checked again' do
      payment = f.payment(:create, :executed, order: @order, espago_charge_id: 'pay_1', settled_at: 2.days.ago)
      stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_1')
        .to_return(status: 200, body: { id: 'pay_1', state: 'executed' }.to_json)

      get finish_payment_path(payment)

      assert_equal 'Delivered', @order.reload.state
    end

    test 'FINISH should keep an order shipped when an answer from before the settlement arrives late' do
      payment = f.payment(:create, :executed, order: @order, espago_charge_id: 'pay_1')
      stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_1').to_return do
        Payment.find(payment.id).update!(settled_at: Time.current)
        { status: 200, body: { id: 'pay_1', state: 'executed', reversable: true }.to_json }
      end

      get finish_payment_path(payment)

      assert_equal 'Shipped', @order.reload.state
    end

    test 'FINISH should not change the state of the payment when the check fails' do
      payment = f.payment(:create, :executed, order: @order, espago_charge_id: 'pay_1')

      [404, 500].each do |status|
        stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_1').to_return(status:)

        get finish_payment_path(payment)

        assert_equal 'executed', payment.reload.state
        assert_equal 'Preparing for Shipment', @order.reload.state
      end
    end

    test 'FINISH should redirect to sign in when signed out' do
      payment = f.payment(:create, order: @order, espago_charge_id: 'pay_1')
      sign_out @user

      get finish_payment_path(payment)

      assert_redirected_to new_user_session_path
    end
  end
end
