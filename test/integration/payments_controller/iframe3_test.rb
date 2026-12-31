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

    test 'IFRAME3 should give the iframe the charge of the payment and the page to go to afterwards' do
      payment = f.payment(:create, order: @order, espago_charge_id: 'pay_1', espago_payment_token: 'token_1')

      get iframe3_payment_path(payment)

      assert_response :success
      assert_select '[data-iframe3-espago-charge-id-value=pay_1][data-iframe3-espago-payment-token-value=token_1]', count: 1
      assert_select '[data-iframe3-finish-path-value=?]', finish_payment_path(payment), count: 1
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
  end
end
