# frozen_string_literal: true
# typed: strict

require 'test_helper'
require 'vcr'

class PaymentsControllerTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    sign_in user
  end

  test 'NEW should give every card radio its own id and label' do
    f.card(:create, user: user)

    get new_payment_path(order_number: order.public_id)

    assert_response :success
    assert_equal 2, user.cards.count
    user.cards.each do |card|
      assert_select 'input[type=radio][id=?][value=?]', card.public_id, card.espago_client_id, count: 1
      assert_select 'label[for=?]', card.public_id, count: 1
    end
    assert_select 'label[for=iframe]', text: 'iFrame', count: 1
  end

  test 'NEW should list the order items at the price they were ordered at' do
    order_item = order.order_items.first #: as !nil
    product = order_item.product #: as !nil
    product.update!(price: 15.00)

    get new_payment_path(order_number: order.public_id)

    assert_response :success
    rows = css_select('table tbody tr').map { |row| row.css('td').map(&:text) }
    assert_equal [[product.title, '$10.00', '1', '$10.00'], ['Total', '', '', '$10.00']], rows
  end

  test 'CREATE should charge apple pay with the encoded wallet token and store it on the payment' do
    VCR.use_cassette('CREATE should charge apple pay with the encoded wallet token and store it on the payment') do
      post payments_path, params: {
        order_number:   order.public_id,
        payment_method: 'apple_pay',
      }
    end
    payment = ::Payment.first #: as !nil

    assert_requested(:post, 'https://start.espago.com/api/apple_pay_token', times: 1) do |req|
      assert_equal 1000, JSON.parse(req.body)['amount']
    end

    assert_requested(:post, 'https://sandbox.espago.com/api/charges', times: 1) do |req|
      body = JSON.parse(req.body)
      token = JSON.parse(Base64.strict_decode64(body['apple_pay']))

      assert_equal %w[data header signature version], token.keys.sort
      assert_equal payment.payment_means, body['apple_pay']
      assert_not_includes req.body, EspagoClient::Sandbox::WalletToken::CARD_NUMBER
      assert_equal '10.00', body['amount']
      assert_equal 'PLN', body['currency']
      assert_equal payment.public_id, body['description']
      assert_nil body['client']
      assert_nil body['cof']
      assert_equal 'elavon_apple_pay', body['channel']
    end

    assert_response :redirect
    assert_includes response.location, 'http://www.example.com/orders/order_'

    assert_equal 'executed', payment.state
    assert_equal order.total_price, payment.amount
    assert_equal 'apple_pay', payment.payment_method
    assert_equal 'elavon_apple_pay', payment.espago_channel
    assert payment.espago_payment_id
    assert payment.espago_client_id
    assert payment.response
    assert_nil payment.cof
    assert_nil payment.espago_payment_token
  end

  test 'CREATE should charge google pay with the encoded wallet token and store it on the payment' do
    VCR.use_cassette('CREATE should charge google pay with the encoded wallet token and store it on the payment') do
      post payments_path, params: {
        order_number:   order.public_id,
        payment_method: 'google_pay',
      }
    end
    payment = ::Payment.first #: as !nil

    assert_requested(:post, 'https://start.espago.com/api/google_pay_token', times: 1) do |req|
      body = JSON.parse(req.body)

      assert_equal Shopik.espago_env.app_id, body['gateway_merchant_id']
      assert_equal false, body['cryptogram']
    end

    assert_requested(:post, 'https://sandbox.espago.com/api/charges', times: 1) do |req|
      body = JSON.parse(req.body)
      token = JSON.parse(Base64.strict_decode64(body['google_pay']))

      assert_equal %w[intermediateSigningKey protocolVersion signature signedMessage], token.keys.sort
      assert_equal payment.payment_means, body['google_pay']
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
    assert_equal order.total_price, payment.amount
    assert_equal 'google_pay', payment.payment_method
    assert_equal 'elavon_google_pay', payment.espago_channel
    assert payment.espago_payment_id
    assert payment.espago_client_id
    assert payment.response
    assert_nil payment.cof
    assert_nil payment.espago_payment_token
  end

  test 'CREATE should not create a wallet payment when the wallet token generator fails' do
    stub_request(:post, 'https://start.espago.com/api/google_pay_token').to_return(status: 500)

    post payments_path, params: {
      order_number:   order.public_id,
      payment_method: 'google_pay',
    }

    assert_redirected_to account_path
    assert_equal 'We are experiencing an issue with your payment!', flash[:alert]
    assert_equal 0, ::Payment.count
    assert_not_requested :post, 'https://sandbox.espago.com/api/charges'
  end

  test 'CREATE should not create a wallet payment when the wallet token generator does not answer' do
    stub_request(:post, 'https://start.espago.com/api/apple_pay_token').to_timeout

    post payments_path, params: {
      order_number:   order.public_id,
      payment_method: 'apple_pay',
    }

    assert_redirected_to account_path
    assert_equal 'We are experiencing an issue with your payment!', flash[:alert]
    assert_equal 0, ::Payment.count
    assert_not_requested :post, 'https://sandbox.espago.com/api/charges'
  end

  test 'CREATE should initialize iframe3 payment when iframe3 payment method' do
    VCR.use_cassette('CREATE should initialize iframe3 payment when iframe3 payment method') do
      post payments_path, params: {
        order_number:   order.public_id,
        payment_method: 'iframe3',
      }
    end
    payment = ::Payment.first #: as !nil

    assert_requested(:post, 'https://sandbox.espago.com/api/charges/init', times: 1) do |req|
      body = JSON.parse(req.body)

      assert_equal '10.00', body['amount']
      assert_equal 'PLN', body['currency']
      assert_equal payment.public_id, body['description']
      assert_nil body['client']
      assert_nil body['cof']
      assert_nil body['channel']
    end

    assert_response :redirect
    assert_includes response.location, "http://www.example.com/payments/#{payment.public_id}/iframe3"

    assert_equal 'new', payment.state
    assert_equal order.total_price, payment.amount
    assert_equal 'iframe3', payment.payment_method
    assert_nil payment.espago_channel
    assert_nil payment.payment_means
    assert payment.espago_payment_id
    assert payment.espago_client_id
    assert payment.response
    assert_nil payment.cof
    assert_equal '5ca0438f-1669-4e11-beb1-037521a52f1e', payment.espago_payment_token
  end

  test 'CREATE should create secure web page payment when secure web page payment method' do
    VCR.use_cassette('CREATE should create secure web page payment when secure web page payment method') do
      post payments_path, params: {
        order_number:   order.public_id,
        payment_method: 'secure_web_page',
      }
    end
    payment = ::Payment.first #: as !nil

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
    assert_equal order.total_price, payment.amount
    assert_equal 'secure_web_page', payment.payment_method
    assert_nil payment.espago_channel
    assert_nil payment.payment_means
    assert payment.espago_payment_id
    assert payment.espago_client_id
    assert payment.response
    assert_nil payment.cof
  end

  test 'CREATE should create iframe payment when iframe payment method' do
    espago_card_token = 'cc_a34spW543uXnlCFSO'
    VCR.use_cassette('CREATE should create iframe payment when iframe payment method') do
      post payments_path, params: {
        order_number:   order.public_id,
        payment_method: 'iframe',
        card_token:     espago_card_token,
      }
    end
    payment = ::Payment.first #: as !nil

    assert_requested(:post, 'https://sandbox.espago.com/api/charges', times: 1) do |req|
      body = JSON.parse(req.body)

      assert_equal '10.00', body['amount']
      assert_equal 'PLN', body['currency']
      assert_equal payment.public_id, body['description']
      assert body['positive_url'].end_with?('/success')
      assert body['negative_url'].end_with?('/rejected')
      assert_equal espago_card_token, body['card']
      assert_nil body['client']
      assert_nil body['cof']
      assert_equal 'elavon_cc', body['channel']
    end

    assert_response :redirect
    assert_includes response.location, 'https://sandbox.espago.com/secure_web_page/pay_'

    assert_equal 'new', payment.state
    assert_equal order.total_price, payment.amount
    assert_equal 'iframe', payment.payment_method
    assert_equal 'elavon_cc', payment.espago_channel
    assert_equal espago_card_token, payment.payment_means
    assert payment.espago_payment_id
    assert payment.espago_client_id
    assert payment.response
    assert_nil payment.cof
  end

  test 'CREATE should create cit payment when espago_client_id payment method' do
    card = user.cards.first #: as !nil
    VCR.use_cassette('CREATE should create cit payment when espago_client_id payment method') do
      post payments_path, params: {
        order_number:   order.public_id,
        payment_method: card.espago_client_id,
      }
    end
    payment = ::Payment.first #: as !nil

    assert_requested(:post, 'https://sandbox.espago.com/api/charges', times: 1) do |req|
      body = JSON.parse(req.body)

      assert_equal '10.00', body['amount']
      assert_equal 'PLN', body['currency']
      assert_equal payment.public_id, body['description']
      assert body['positive_url'].end_with?('/success')
      assert body['negative_url'].end_with?('/rejected')
      assert_equal card.espago_client_id, body['client']
      assert_nil body['card']
      assert_nil body['cof']
      assert_equal 'elavon_cc', body['channel']
    end

    assert_response :redirect
    assert_includes response.location, 'https://sandbox.espago.com/secure_web_page/pay_'

    assert_equal 'new', payment.state
    assert_equal order.total_price, payment.amount
    assert_equal 'cit', payment.payment_method
    assert_equal 'elavon_cc', payment.espago_channel
    assert_equal card.espago_client_id, payment.payment_means
    assert payment.espago_payment_id
    assert payment.espago_client_id
    assert payment.response
    assert_nil payment.cof
  end

  test 'CREATE should create storing payment when cof=storing' do
    VCR.use_cassette('CREATE should create storing payment when cof=storing') do
      post payments_path, params: {
        order_number:   order.public_id,
        payment_method: 'secure_web_page',
        cof:            'storing',
      }
    end
    payment = ::Payment.first #: as !nil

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
    assert_equal order.total_price, payment.amount
    assert_equal 'secure_web_page', payment.payment_method
    assert payment.espago_payment_id
    assert payment.espago_client_id
    assert payment.response
    assert_equal 'storing', payment.cof
  end

  test 'CREATE should mark the payment uncertain when Espago does not answer in time' do
    stub_request(:post, 'https://sandbox.espago.com/api/charges').to_raise(Net::ReadTimeout)

    post payments_path, params: {
      order_number:   order.public_id,
      payment_method: 'iframe',
      card_token:     'cc_a34spW543uXnlCFSO',
    }
    payment = ::Payment.first #: as !nil

    assert_redirected_to order_path(order)
    assert_equal 'We are experiencing an issue with your payment!', flash[:alert]
    assert_equal 'timeout', payment.state
    assert_equal 'Payment Error', order.reload.state
  end

  test 'CREATE should mark the payment as a client error when Espago refuses the request' do
    stub_request(:post, 'https://sandbox.espago.com/api/charges')
      .to_return(status: 422, body: '{"errors":[{"code":"card:blank","message":"Card can\'t be blank","param":"card","type":"card_error"}]}')

    post payments_path, params: {
      order_number:   order.public_id,
      payment_method: 'iframe',
      card_token:     'cc_a34spW543uXnlCFSO',
    }
    payment = ::Payment.first #: as !nil

    assert_redirected_to order_path(order)
    assert_equal 'Payment rejected!', flash[:alert]
    assert_equal 'client_error', payment.state
    assert_equal 'Payment Error', order.reload.state
  end

  test 'CREATE should raise redirect_to account_path and show alert when payment_method not provided' do
    post payments_path, params: {
      order_number: order.public_id,
    }

    assert_redirected_to account_path
    assert_equal 'We are experiencing an issue with your payment!', flash[:alert]
  end

  test 'CREATE should raise redirect_to account_path and show alert when payment_number not provided' do
    post payments_path, params: {
      payment_method: 'secure_web_page',
    }

    assert_redirected_to account_path
    assert_equal 'We are experiencing an issue with your payment!', flash[:alert]
  end

  test 'REVERSE should reverse payment' do
    reversable_payment = f.payment(:create, state: 'executed', espago_payment_id: 'pay_a34umN5BSYK2nMN-', order:)
    VCR.use_cassette('REVERSE should reverse payment') do
      post reverse_payment_path(reversable_payment)
    end
    assert_response :redirect
    assert_includes response.location, 'http://www.example.com/orders/order_'

    assert_requested(:delete, 'https://sandbox.espago.com/api/charges/pay_a34umN5BSYK2nMN-', times: 1)

    reversable_payment.reload
    assert_equal 'reversed', reversable_payment.state
  end

  test 'REVERSE should redirect_to account_path and show alert when payment is not reversable' do
    reversable_payment = f.payment(:create, order:)
    post reverse_payment_path(reversable_payment)

    assert_redirected_to account_path
    assert_equal 'We are experiencing an issue with your payment!', flash[:alert]
  end

  test 'REFUND should refund payment' do
    refundable_payment = f.payment(:create, state: 'finalized', espago_payment_id: 'pay_a29zMWhroJ8j9BZv', order:)
    VCR.use_cassette('REFUND should refund payment') do
      post refund_payment_path(refundable_payment)
    end

    assert_response :redirect
    assert_includes response.location, 'http://www.example.com/orders/order_'

    assert_requested(:post, 'https://sandbox.espago.com/api/charges/pay_a29zMWhroJ8j9BZv/refund', times: 1)

    refundable_payment.reload
    assert_equal 'refunded', refundable_payment.state
  end

  test 'REFUND should redirect_to account_path and show alert when payment is not refundable' do
    refundable_payment = f.payment(:create, order:)
    post reverse_payment_path(refundable_payment)

    assert_redirected_to account_path
    assert_equal 'We are experiencing an issue with your payment!', flash[:alert]
  end

  private

  #: -> User
  def user
    @user ||= f.user(:create, :with_order, :with_card) #: User?
  end

  #: -> Order
  def order
    @order ||= user.orders.first #: Order?
    @order #: as !nil
  end
end
