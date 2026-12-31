# typed: strict
# frozen_string_literal: true

require 'test_helper'

module PaymentsControllerTest
  class CreateErrorsTest < ActionDispatch::IntegrationTest
    include Devise::Test::IntegrationHelpers

    setup do
      @user = f.user(:create) #: User
      @order = f.order(:create, user: @user) #: Order
      sign_in @user
    end

    test 'CREATE should not start a payment without an integration' do
      post payments_path, params: { order_number: @order.public_id }

      assert_redirected_to account_path
      assert_equal 'We are experiencing an issue with your payment!', flash[:alert]
      assert_equal 0, @order.payments.count
    end

    test 'CREATE should not start a payment with an integration it does not know' do
      card = f.card(:create, user: @user)

      ['saved_card', 'blik', card.espago_client_id].each do |integration|
        post payments_path, params: { order_number: @order.public_id, integration: }

        assert_redirected_to account_path
        assert_equal 'We are experiencing an issue with your payment!', flash[:alert]
      end
      assert_equal 0, @order.payments.count
    end

    test 'CREATE should not start a payment without an order' do
      post payments_path, params: { integration: 'secure_web_page' }

      assert_redirected_to account_path
      assert_equal 'We are experiencing an issue with your payment!', flash[:alert]
    end

    test 'CREATE should not pay for an order of another user' do
      order = f.order(:create)
      register = stub_request(:post, 'https://sandbox.espago.com/api/secure_web_page_register')

      post payments_path, params: { order_number: order.public_id, integration: 'secure_web_page' }

      assert_redirected_to account_path
      assert_equal 'We are experiencing an issue with your payment!', flash[:alert]
      assert_equal 0, order.payments.count
      assert_not_requested register
    end

    test 'CREATE should not pay for an order that already has an unfinished or successful payment' do
      charge = stub_request(:post, 'https://sandbox.espago.com/api/charges')

      %w[new unconfirmed executed refunded].each do |state|
        order = f.order(:create, user: @user)
        f.payment(:create, order:, state:)

        post payments_path, params: { order_number: order.public_id, integration: 'iframe', card_token: 'cc_1' }

        assert_redirected_to order_path(order)
        assert_equal 'This order already has a payment!', flash[:alert]
        assert_equal 1, order.payments.count
      end
      assert_not_requested charge
    end

    test 'CREATE should not pay for an order that was cancelled in the meantime' do
      @order.update!(cancelled_at: Time.current)
      charge = stub_request(:post, 'https://sandbox.espago.com/api/charges')

      post payments_path, params: { order_number: @order.public_id, integration: 'iframe', card_token: 'cc_1' }

      assert_redirected_to order_path(@order)
      assert_equal 'This order was cancelled!', flash[:alert]
      assert_equal 0, @order.payments.count
      assert_not_requested charge
    end

    test 'CREATE should not charge a card of another user' do
      card = f.card(:create, espago_client_id: 'cli_another_user')
      charge = stub_request(:post, 'https://sandbox.espago.com/api/charges')

      post payments_path, params: { order_number: @order.public_id, integration: card.public_id }

      assert_redirected_to account_path
      assert_equal 'We are experiencing an issue with your payment!', flash[:alert]
      assert_equal 0, @order.payments.count
      assert_not_requested charge
    end

    test 'CREATE should not charge an expired card' do
      card = f.card(:create, user: @user, year: 1.month.ago.year, month: 1.month.ago.month)
      charge = stub_request(:post, 'https://sandbox.espago.com/api/charges')

      post payments_path, params: { order_number: @order.public_id, integration: card.public_id }

      assert_redirected_to account_path
      assert_equal 'This card has expired!', flash[:alert]
      assert_equal 0, @order.payments.count
      assert_not_requested charge
    end

    test 'CREATE should not create a wallet payment when the wallet token generator fails' do
      stub_request(:post, 'https://start.espago.com/api/google_pay_token').to_return(status: 500)

      post payments_path, params: { order_number: @order.public_id, integration: 'google_pay' }

      assert_redirected_to account_path
      assert_equal 'We are experiencing an issue with your payment!', flash[:alert]
      assert_equal 0, @order.payments.count
      assert_not_requested :post, 'https://sandbox.espago.com/api/charges'
    end

    test 'CREATE should not create a wallet payment when the wallet token generator does not answer' do
      stub_request(:post, 'https://start.espago.com/api/apple_pay_token').to_timeout

      post payments_path, params: { order_number: @order.public_id, integration: 'apple_pay' }

      assert_redirected_to account_path
      assert_equal 'We are experiencing an issue with your payment!', flash[:alert]
      assert_equal 0, @order.payments.count
      assert_not_requested :post, 'https://sandbox.espago.com/api/charges'
    end

    test 'CREATE should not charge when the request cannot be logged' do
      charge = stub_request(:post, 'https://sandbox.espago.com/api/charges')
      failure = -> { raise ActiveRecord::StatementInvalid, 'database is locked' }
      ::Request.set_callback(:create, :before, failure)

      assert_raises(ActiveRecord::StatementInvalid) do
        post payments_path, params: { order_number: @order.public_id, integration: 'iframe', card_token: 'cc_1' }
      end
      assert_not_requested charge
    ensure
      ::Request.skip_callback(:create, :before, failure)
    end

    test 'CREATE should leave a direct charge unconfirmed when Espago does not answer in time' do
      stub_request(:post, 'https://sandbox.espago.com/api/charges').to_raise(Net::ReadTimeout)
      stub_request(:get, %r{/api/charges/external_id/pay_}).to_return(status: 404)

      post payments_path, params: { order_number: @order.public_id, integration: 'iframe', card_token: 'cc_1' }
      payment = @order.payments.sole

      assert_redirected_to order_path(@order)
      assert_equal 'We are experiencing an issue with your payment!', flash[:alert]
      assert_equal 'unconfirmed', payment.state
      assert_equal 'Payment in Progress', @order.reload.state

      assert_equal %w[create_charge find_charge], payment.requests.map(&:action)

      response = payment.requests.create_charge.sole.response #: as !nil
      assert_nil response.http_status
      assert_equal 'timeout', response.http_error
      assert_nil response.raw_body
      assert_nil response.body
      assert_equal 'timeout', response.state
    end

    test 'CREATE should leave a direct charge unconfirmed when Espago answers with a server error' do
      stub_request(:post, 'https://sandbox.espago.com/api/charges').to_return(status: 502)
      stub_request(:get, %r{/api/charges/external_id/pay_}).to_return(status: 404)

      post payments_path, params: { order_number: @order.public_id, integration: 'iframe', card_token: 'cc_1' }

      assert_equal 'We are experiencing an issue with your payment!', flash[:alert]
      assert_equal 'unconfirmed', @order.payments.sole.state
      assert_not_predicate @order.reload, :accepts_payment?
    end

    test 'CREATE should find the charge by its external_id when Espago does not answer in time' do
      stub_request(:post, 'https://sandbox.espago.com/api/charges').to_raise(Net::ReadTimeout)
      stub_request(:get, %r{/api/charges/external_id/pay_}).to_return(status: 200, body: { id: 'pay_1', state: 'executed' }.to_json)

      post payments_path, params: { order_number: @order.public_id, integration: 'iframe', card_token: 'cc_1' }
      payment = @order.payments.sole

      assert_requested(:post, 'https://sandbox.espago.com/api/charges') { |req| JSON.parse(req.body)['external_id'] == payment.public_id }
      assert_requested(:get, "https://sandbox.espago.com/api/charges/external_id/#{payment.public_id}")
      assert_equal 'Payment successful!', flash[:notice]
      assert_equal 'executed', payment.state
      assert_equal 'pay_1', payment.espago_charge_id
      assert_equal 'Shipped', @order.reload.state
    end

    test 'CREATE should keep a charge that was found before the request for it timed out' do
      stub_request(:post, 'https://sandbox.espago.com/api/charges').to_return do
        @order.payments.sole.update!(state: 'executed', espago_charge_id: 'pay_1')
        raise Net::ReadTimeout
      end
      stub_request(:get, %r{/api/charges/}).to_timeout

      post payments_path, params: { order_number: @order.public_id, integration: 'iframe', card_token: 'cc_1' }

      assert_equal 'executed', @order.payments.sole.state
      assert_equal 'Payment successful!', flash[:notice]
    end

    test 'CREATE should refuse the payment when Espago does not answer before sending the customer to a page' do
      stub_request(:post, 'https://sandbox.espago.com/api/secure_web_page_register').to_timeout
      stub_request(:post, 'https://sandbox.espago.com/api/charges/init').to_return(status: 502)

      %w[secure_web_page iframe3].each do |integration|
        order = f.order(:create, user: @user)

        post payments_path, params: { order_number: order.public_id, integration: }

        assert_redirected_to order_path(order)
        assert_equal "We couldn't start your payment. Please try again!", flash[:alert]
        assert_equal 'refused', order.payments.sole.state
        assert_equal 'Unpaid', order.reload.state
      end
    end

    test 'CREATE should refuse the payment when Espago refuses the request' do
      errors = '{"errors":[{"code":"card:blank","message":"Card can\'t be blank","param":"card","type":"card_error"}]}'
      stub_request(:post, 'https://sandbox.espago.com/api/charges').to_return(status: 422, body: errors)

      post payments_path, params: { order_number: @order.public_id, integration: 'iframe', card_token: 'cc_1' }
      payment = @order.payments.sole

      assert_redirected_to order_path(@order)
      assert_equal "We couldn't start your payment. Please try again!", flash[:alert]
      assert_equal 'refused', payment.state
      assert_equal 'Unpaid', @order.reload.state

      response = payment.responses.sole
      assert_equal 422, response.http_status
      assert_equal 'client_error', response.http_error
      assert_equal errors, response.raw_body
      assert_nil response.body
      assert_equal 'client_error', response.state
    end
  end
end
