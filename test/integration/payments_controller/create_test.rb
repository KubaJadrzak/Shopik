# typed: strict
# frozen_string_literal: true

require 'test_helper'
require 'vcr'

module PaymentsControllerTest
  class CreateTest < ActionDispatch::IntegrationTest
    include Devise::Test::IntegrationHelpers

    setup do
      @user = f.user(:create) #: User
      @order = f.order(:create, user: @user) #: Order
      sign_in @user
    end

    test 'CREATE should charge apple pay with the encoded wallet token' do
      VCR.use_cassette('CREATE should charge apple pay with the encoded wallet token') do
        post payments_path, params: {
          order_number:   @order.public_id,
          payment_method: 'apple_pay',
        }
      end
      payment = @order.payments.sole

      assert_requested(:post, 'https://start.espago.com/api/apple_pay_token', times: 1) do |req|
        assert_equal 1000, JSON.parse(req.body)['amount']
      end

      assert_requested(:post, 'https://sandbox.espago.com/api/charges', times: 1) do |req|
        body = JSON.parse(req.body)
        token = JSON.parse(Base64.strict_decode64(body['apple_pay']))

        assert_equal %w[data header signature version], token.keys.sort
        assert_not_includes req.body, EspagoClient::Sandbox::WalletToken::CARD_NUMBER
        assert_equal '10.00', body['amount']
        assert_equal 'PLN', body['currency']
        assert_equal payment.public_id, body['description']
        assert_nil body['client']
        assert_nil body['cof']
        assert_equal 'elavon_apple_pay', body['channel']
      end

      assert_redirected_to order_path(@order)

      assert_equal 'executed', payment.state
      assert_equal @order.total_price, payment.amount
      assert_equal 'PLN', payment.currency
      assert_equal 'apple_pay', payment.payment_method
      assert_equal 'elavon_apple_pay', payment.espago_channel
      assert payment.espago_charge_id
      assert payment.espago_client_id
      assert_equal %w[create_charge check_charge], payment.requests.map(&:action)
      assert_nil payment.cof
      assert_nil payment.espago_payment_token
    end

    test 'CREATE should charge google pay with the encoded wallet token' do
      VCR.use_cassette('CREATE should charge google pay with the encoded wallet token') do
        post payments_path, params: {
          order_number:   @order.public_id,
          payment_method: 'google_pay',
        }
      end
      payment = @order.payments.sole

      assert_requested(:post, 'https://start.espago.com/api/google_pay_token', times: 1) do |req|
        body = JSON.parse(req.body)

        assert_equal Shopik.espago_env.app_id, body['gateway_merchant_id']
        assert_equal false, body['cryptogram']
      end

      assert_requested(:post, 'https://sandbox.espago.com/api/charges', times: 1) do |req|
        body = JSON.parse(req.body)
        token = JSON.parse(Base64.strict_decode64(body['google_pay']))

        assert_equal %w[intermediateSigningKey protocolVersion signature signedMessage], token.keys.sort
        assert_not_includes req.body, EspagoClient::Sandbox::WalletToken::CARD_NUMBER
        assert_equal '10.00', body['amount']
        assert_equal 'PLN', body['currency']
        assert_equal payment.public_id, body['description']
        assert_nil body['client']
        assert_nil body['cof']
        assert_equal 'elavon_google_pay', body['channel']
      end

      assert_response :redirect
      assert_includes response.location, 'https://sandbox.espago.com/secure_web_page/pay_'

      assert_equal 'new', payment.state
      assert_equal @order.total_price, payment.amount
      assert_equal 'google_pay', payment.payment_method
      assert_equal 'elavon_google_pay', payment.espago_channel
      assert payment.espago_charge_id
      assert payment.espago_client_id
      assert_equal %w[create_charge], payment.requests.map(&:action)
      assert_nil payment.cof
      assert_nil payment.espago_payment_token
    end

    test 'CREATE should initialize iframe3 payment when iframe3 payment method' do
      VCR.use_cassette('CREATE should initialize iframe3 payment when iframe3 payment method') do
        post payments_path, params: {
          order_number:   @order.public_id,
          payment_method: 'iframe3',
        }
      end
      payment = @order.payments.sole

      assert_requested(:post, 'https://sandbox.espago.com/api/charges/init', times: 1) do |req|
        body = JSON.parse(req.body)

        assert_equal '10.00', body['amount']
        assert_equal 'PLN', body['currency']
        assert_equal payment.public_id, body['description']
        assert_nil body['client']
        assert_nil body['cof']
        assert_nil body['channel']
      end

      assert_redirected_to iframe3_payment_path(payment)

      assert_equal 'new', payment.state
      assert_equal @order.total_price, payment.amount
      assert_equal 'iframe3', payment.payment_method
      assert_nil payment.espago_channel
      assert payment.espago_charge_id
      assert payment.espago_client_id
      assert_equal %w[start_iframe3], payment.requests.map(&:action)
      assert_nil payment.cof
      assert_equal '5ca0438f-1669-4e11-beb1-037521a52f1e', payment.espago_payment_token
    end

    test 'CREATE should create secure web page payment when secure web page payment method' do
      VCR.use_cassette('CREATE should create secure web page payment when secure web page payment method') do
        post payments_path, params: {
          order_number:   @order.public_id,
          payment_method: 'secure_web_page',
        }
      end
      payment = @order.payments.sole

      assert_requested(:post, 'https://sandbox.espago.com/api/secure_web_page_register', times: 1) do |req|
        body = JSON.parse(req.body)

        assert_equal '10.00', body['amount']
        assert_equal 'PLN', body['currency']
        assert_equal payment.public_id, body['description']
        assert body['positive_url'].end_with?('/success')
        assert body['negative_url'].end_with?('/rejected')
        assert_nil body['client']
        assert_nil body['cof']
        assert_nil body['channel']
      end

      assert_response :redirect
      assert_includes response.location, 'https://sandbox.espago.com/secure_web_page/pay_'

      assert_equal 'new', payment.state
      assert_equal @order.total_price, payment.amount
      assert_equal 'secure_web_page', payment.payment_method
      assert_nil payment.espago_channel
      assert payment.espago_charge_id
      assert payment.espago_client_id
      assert_equal %w[register_web_page], payment.requests.map(&:action)
      assert_nil payment.cof
    end

    test 'CREATE should create iframe payment when iframe payment method' do
      VCR.use_cassette('CREATE should create iframe payment when iframe payment method') do
        post payments_path, params: {
          order_number:   @order.public_id,
          payment_method: 'iframe',
          card_token:     'cc_a34spW543uXnlCFSO',
        }
      end
      payment = @order.payments.sole

      assert_requested(:post, 'https://sandbox.espago.com/api/charges', times: 1) do |req|
        body = JSON.parse(req.body)

        assert_equal '10.00', body['amount']
        assert_equal 'PLN', body['currency']
        assert_equal payment.public_id, body['description']
        assert body['positive_url'].end_with?('/success')
        assert body['negative_url'].end_with?('/rejected')
        assert_equal 'cc_a34spW543uXnlCFSO', body['card']
        assert_nil body['client']
        assert_nil body['cof']
        assert_equal 'elavon_cc', body['channel']
      end

      assert_response :redirect
      assert_includes response.location, 'https://sandbox.espago.com/secure_web_page/pay_'

      assert_equal 'new', payment.state
      assert_equal @order.total_price, payment.amount
      assert_equal 'iframe', payment.payment_method
      assert_equal 'elavon_cc', payment.espago_channel
      assert payment.espago_charge_id
      assert payment.espago_client_id
      assert_equal %w[create_charge], payment.requests.map(&:action)
      assert_nil payment.cof
    end

    test 'CREATE should charge a saved card through its espago client' do
      card = f.card(:create, user: @user, espago_client_id: 'cli_9d05-phkJnJOajc0')

      VCR.use_cassette('CREATE should charge a saved card through its espago client') do
        post payments_path, params: {
          order_number:   @order.public_id,
          payment_method: card.public_id,
        }
      end
      payment = @order.payments.sole

      assert_requested(:post, 'https://sandbox.espago.com/api/charges', times: 1) do |req|
        body = JSON.parse(req.body)

        assert_equal '10.00', body['amount']
        assert_equal 'PLN', body['currency']
        assert_equal payment.public_id, body['description']
        assert body['positive_url'].end_with?('/success')
        assert body['negative_url'].end_with?('/rejected')
        assert_equal 'cli_9d05-phkJnJOajc0', body['client']
        assert_nil body['card']
        assert_nil body['cof']
        assert_equal 'elavon_cc', body['channel']
      end

      assert_response :redirect
      assert_includes response.location, 'https://sandbox.espago.com/secure_web_page/pay_'

      assert_equal 'new', payment.state
      assert_equal @order.total_price, payment.amount
      assert_equal 'saved_card', payment.payment_method
      assert_equal 'elavon_cc', payment.espago_channel
      assert payment.espago_charge_id
      assert payment.espago_client_id
      assert_equal %w[create_charge], payment.requests.map(&:action)
      assert_nil payment.cof
    end

    test 'CREATE should create storing payment when the customer saves the card' do
      VCR.use_cassette('CREATE should create storing payment when the customer saves the card') do
        post payments_path, params: {
          order_number:   @order.public_id,
          payment_method: 'secure_web_page',
          save_card:      'true',
        }
      end
      payment = @order.payments.sole

      assert_requested(:post, 'https://sandbox.espago.com/api/secure_web_page_register', times: 1) do |req|
        body = JSON.parse(req.body)

        assert_equal '10.00', body['amount']
        assert_equal 'PLN', body['currency']
        assert_equal payment.public_id, body['description']
        assert body['positive_url'].end_with?('/success')
        assert body['negative_url'].end_with?('/rejected')
        assert_nil body['client']
        assert_equal 'storing', body['cof']
      end

      assert_response :redirect
      assert_includes response.location, 'https://sandbox.espago.com/secure_web_page/pay_'

      assert_equal 'new', payment.state
      assert_equal @order.total_price, payment.amount
      assert_equal 'secure_web_page', payment.payment_method
      assert payment.espago_charge_id
      assert payment.espago_client_id
      assert_equal %w[register_web_page], payment.requests.map(&:action)
      assert_equal 'storing', payment.cof
    end

    test 'CREATE should not save a card from a wallet or a saved card' do
      card = f.card(:create, user: @user)
      stub_request(:post, 'https://start.espago.com/api/apple_pay_token').to_return(status: 201, body: { json: 'token' }.to_json)
      stub_request(:post, 'https://sandbox.espago.com/api/charges')
        .to_return(status: 201, body: { id: 'pay_1', state: 'tds_redirected', redirect_url: 'https://sandbox.espago.com/3ds' }.to_json)

      ['apple_pay', card.public_id].each do |payment_method|
        order = f.order(:create, user: @user)

        post payments_path, params: { order_number: order.public_id, payment_method:, save_card: 'true' }

        assert_nil order.payments.sole.cof
      end
      assert_requested(:post, 'https://sandbox.espago.com/api/charges', times: 2) { |req| !JSON.parse(req.body).key?('cof') }
    end

    test 'CREATE should log the request as it was sent and the response as it was received' do
      charge = { id: 'pay_1', state: 'tds_redirected', redirect_url: 'https://sandbox.espago.com/3ds', acquirer: 'elavon' }.to_json
      stub_request(:post, 'https://sandbox.espago.com/api/charges').to_return(status: 201, body: charge)

      post payments_path, params: {
        order_number:   @order.public_id,
        payment_method: 'iframe',
        card_token:     'cc_a34spW543uXnlCFSO',
      }
      payment = @order.payments.sole

      request = payment.requests.sole
      assert_equal 'create_charge', request.action
      assert_equal 'post', request.http_method
      assert_equal 'api/charges', request.path
      assert_requested(:post, 'https://sandbox.espago.com/api/charges', body: request.raw_body, times: 1)

      response = request.response #: as !nil
      assert_equal payment, response.payment
      assert_equal 201, response.http_status
      assert_nil response.http_error
      assert_equal charge, response.raw_body
      assert_instance_of EspagoClient::Model::Charge, response.body
      assert_equal 'tds_redirected', response.state
    end
  end
end
