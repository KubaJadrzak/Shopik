# typed: strict
# frozen_string_literal: true

require 'test_helper'

module PaymentsControllerTest
  class Iframe3Test < ActionDispatch::IntegrationTest
    include Devise::Test::IntegrationHelpers

    setup do
      @user = f.user(:create) #: User
      @order = f.order(:create, user: @user) #: Order
      sign_in @user
    end

    test 'IFRAME3 should show the iframe3 page to the owner of the payment' do
      get iframe3_payment_path(f.payment(:create, order: @order, espago_charge_id: 'pay_1'))

      assert_response :success
      assert_select '.iframe3'
    end

    test 'IFRAME3 should run the scripts of Espago against the environment that ESPAGO_BASE_URL names' do
      base_url = ENV.fetch('ESPAGO_BASE_URL')
      payment = f.payment(:create, order: @order, espago_charge_id: 'pay_1')

      { 'https://sandbox.espago.com' => 'false', 'https://live.example.com' => 'true' }.each do |url, live|
        ENV['ESPAGO_BASE_URL'] = url

        get iframe3_payment_path(payment)

        assert_select '[data-controller=iframe3][data-iframe3-live-value=?]', live, count: 1
      end
    ensure
      ENV['ESPAGO_BASE_URL'] = base_url
    end

    test 'IFRAME3 should not show the iframe3 page of a payment of another user' do
      get iframe3_payment_path(f.payment(:create, espago_charge_id: 'pay_1'))

      assert_redirected_to account_path
      assert_equal 'We are experiencing an issue with your payment!', flash[:alert]
    end

    test 'IFRAME3_CALLBACK should check the payment and redirect its owner to the order' do
      payment = f.payment(:create, order: @order, espago_charge_id: 'pay_1')
      stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_1')
        .to_return(status: 200, body: { id: 'pay_1', state: 'executed' }.to_json)

      post iframe3_callback_payments_path, params: { espago_charge_id: 'pay_1' }

      assert_redirected_to order_path(@order)
      assert_equal 'Payment successful!', flash[:notice]
      assert_equal 'executed', payment.reload.state
    end

    test 'IFRAME3_CALLBACK should not check a payment of another user' do
      f.payment(:create, espago_charge_id: 'pay_1')
      check = stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_1')

      post iframe3_callback_payments_path, params: { espago_charge_id: 'pay_1' }

      assert_redirected_to account_path
      assert_equal 'We are experiencing an issue with your payment!', flash[:alert]
      assert_not_requested check
    end
  end
end
