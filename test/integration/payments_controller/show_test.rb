# typed: strict
# frozen_string_literal: true

require 'test_helper'

module PaymentsControllerTest
  class ShowTest < ActionDispatch::IntegrationTest
    include Devise::Test::IntegrationHelpers

    setup do
      @user = f.user(:create) #: User
      @order = f.order(:create, user: @user) #: Order
      sign_in @user
    end

    test 'SHOW should show the integration, and the payment method once it is known' do
      payment = f.payment(:create, order: @order, integration: 'iframe3')

      get payment_path(payment)

      assert_select 'div:has(> strong:contains("Integration:"))', text: 'Integration: iFrame 3.0', count: 1
      assert_select 'div:has(> strong:contains("Payment Method:"))', text: 'Payment Method: N/A', count: 1

      payment.update!(payment_method: 'google_pay')
      get payment_path(payment)

      assert_select 'div:has(> strong:contains("Payment Method:"))', text: 'Payment Method: Google Pay', count: 1
    end

    test 'SHOW should show the amount in zloty, and N/A for what Espago has not said yet' do
      payment = f.payment(:create, order: @order, amount: 35.90)

      get payment_path(payment)

      assert_select 'div:has(> strong:contains("Amount:"))', text: 'Amount: 35.90 zł', count: 1
      assert_select 'div:has(> strong:contains("Transaction ID:"))', text: 'Transaction ID: N/A', count: 1
    end

    test 'SHOW should list requests and back requests in the order they happened' do
      payment = f.payment(:create, order: @order, state: 'refunded')
      registration = f.request(:create, payment:, action: :register_web_page, created_at: 5.minutes.ago)
      f.response(:create, payment:, request: registration, http_status: 201, raw_body: { state: 'new' }.to_json, created_at: 5.minutes.ago)
      f.response(:create, payment:, raw_body: { state: 'executed' }.to_json, created_at: 4.minutes.ago)
      check = f.request(:create, payment:, action: :check_charge, created_at: 3.minutes.ago)
      f.response(:create, payment:, request: check, http_error: 'timeout', raw_body: nil, created_at: 3.minutes.ago)
      refund = f.request(:create, payment:, action: :refund_charge, created_at: 2.minutes.ago)
      f.response(
        :create,
        payment:,
        request:     refund,
        http_status: 201,
        raw_body:    { state: 'executed', currency: 'PLN', last_refund: { amount: '10.00', state: 'rejected' } }.to_json,
        created_at:  2.minutes.ago,
      )
      f.request(:create, payment:, action: :check_charge, created_at: 1.minute.ago)

      get payment_path(payment)

      assert_response :success
      rows = css_select('.espago-history-entry summary').map { |row| row.css('> span').drop(1).map { |cell| cell.text.strip } }
      assert_equal(
        [
          ['Register web page', '201', 'New', ''],
          ['Back request', '', 'Executed', ''],
          ['Check charge', 'No response', 'Timeout', ''],
          ['Refund charge', '201', 'Executed', 'Refund 10.00 PLN: rejected'],
          ['Check charge', 'No response', '', ''],
        ], rows,
      )
      assert_select '.espago-history-entry summary.text-body-secondary', count: 2
    end

    test 'SHOW should grey out the requests that only look something up' do
      payment = f.payment(:create, order: @order)
      %i[refund_charge check_charge find_charge find_refund].each { |action| f.request(:create, payment:, action:) }

      get payment_path(payment)

      greyed_out = css_select('.espago-history-entry summary.text-body-secondary > span:nth-child(2)').map(&:text)
      assert_equal ['Check charge', 'Find charge', 'Find refund'], greyed_out
    end

    test 'SHOW should pretty-print JSON bodies and show other bodies as they are' do
      payment = f.payment(:create, order: @order)
      request = f.request(:create, payment:, action: :create_charge, http_method: 'post', path: 'api/charges', raw_body: '{"amount":"10.00"}')
      f.response(:create, payment:, request:, http_status: 502, http_error: 'server_error', raw_body: '<h1>Bad Gateway</h1>')

      get payment_path(payment)

      assert_response :success
      assert_select '.espago-history-entry code', text: 'POST api/charges'
      assert_equal ["{\n  \"amount\": \"10.00\"\n}", '<h1>Bad Gateway</h1>'], css_select('.espago-history-entry pre').map(&:text)
    end

    test 'SHOW should say when nothing was sent yet' do
      get payment_path(f.payment(:create, order: @order))

      assert_response :success
      assert_select 'p', text: 'No requests yet'
    end

    test 'SHOW should not show a payment of another user' do
      get payment_path(f.payment(:create))

      assert_redirected_to account_path
      assert_equal 'We are experiencing an issue with your payment!', flash[:alert]
    end
  end
end
