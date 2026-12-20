# frozen_string_literal: true
# typed: strict

require 'test_helper'
require 'vcr'

class PaymentsControllerTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers
  include ActiveJob::TestHelper

  setup do
    sign_in user
  end

  test 'NEW should give every card radio its own id and label' do
    f.card(:create, user: user)

    get new_payment_path(order_number: order.public_id)

    assert_response :success
    assert_equal 2, user.cards.count
    user.cards.each do |card|
      assert_select 'input[type=radio][id=?][value=?]', card.public_id, card.public_id, count: 1
      assert_select 'label[for=?]', card.public_id, count: 1
    end
    assert_select 'label[for=iframe]', text: 'iFrame (legacy)', count: 1
    assert_select '#espago_form input[type=checkbox][name=cof][value=storing]', count: 1
  end

  test 'NEW should show equal order items as one line with their count' do
    hat = f.product(:create, title: 'Hat', price: 5.00)
    order.order_items.create!([{ product: hat, price: 5.00 }, { product: hat, price: 5.00 }, { product: hat, price: 4.00 }])

    get new_payment_path(order_number: order.public_id)

    rows = css_select('table tbody tr').map { |row| row.css('td').map(&:text) }
    assert_equal [['Hat', '5.00 zł', '2', '10.00 zł'], ['Hat', '4.00 zł', '1', '4.00 zł']], rows[1..2]
  end

  test 'NEW should not offer an expired card' do
    expired = f.card(:create, user:, year: 1.month.ago.year, month: 1.month.ago.month)

    get new_payment_path(order_number: order.public_id)

    assert_response :success
    assert_select 'input[type=radio][value^=card_]', count: 1
    assert_select 'input[type=radio][value=?]', expired.public_id, count: 0
  end

  test 'NEW should list the order items at the price they were ordered at' do
    order_item = order.order_items.first #: as !nil
    product = order_item.product #: as !nil
    product.update!(price: 15.00)

    get new_payment_path(order_number: order.public_id)

    assert_response :success
    rows = css_select('table tbody tr').map { |row| row.css('td').map(&:text) }
    assert_equal [[product.title, '10.00 zł', '1', '10.00 zł'], ['Total', '', '', '10.00 zł']], rows
  end

  test 'NEW should not show the payment page for an order of another user' do
    get new_payment_path(order_number: f.order(:create).public_id)

    assert_payment_error
  end

  test 'NEW and CREATE should go to the order when it already has an unfinished or successful payment' do
    charge = stub_request(:post, 'https://sandbox.espago.com/api/charges')

    %w[new unconfirmed executed refunded].each do |state|
      order = f.payment(:create, order: f.order(:create, user:), state:).order #: as !nil

      get new_payment_path(order_number: order.public_id)
      assert_redirected_to order_path(order)

      post payments_path, params: { order_number: order.public_id, payment_method: 'iframe', card_token: 'cc_1' }
      assert_redirected_to order_path(order)
      assert_equal 'This order already has a payment!', flash[:alert]
      assert_equal 1, order.payments.count
    end
    assert_not_requested charge
  end

  test 'CREATE should charge apple pay with the encoded wallet token' do
    VCR.use_cassette('CREATE should charge apple pay with the encoded wallet token') do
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
    assert payment.espago_charge_id
    assert payment.espago_client_id
    assert_equal %w[create_charge], payment.requests.map(&:action)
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
    assert payment.espago_charge_id
    assert payment.espago_client_id
    assert_equal %w[start_iframe3], payment.requests.map(&:action)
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
    assert payment.espago_charge_id
    assert payment.espago_client_id
    assert_equal %w[register_web_page], payment.requests.map(&:action)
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
    assert payment.espago_charge_id
    assert payment.espago_client_id
    assert_equal %w[create_charge], payment.requests.map(&:action)
    assert_nil payment.cof
  end

  test 'CREATE should log the request as it was sent and the response as it was received' do
    charge = { id: 'pay_1', state: 'tds_redirected', redirect_url: 'https://sandbox.espago.com/3ds', acquirer: 'elavon' }.to_json
    stub_request(:post, 'https://sandbox.espago.com/api/charges').to_return(status: 201, body: charge)

    post payments_path, params: {
      order_number:   order.public_id,
      payment_method: 'iframe',
      card_token:     'cc_a34spW543uXnlCFSO',
    }
    payment = ::Payment.first #: as !nil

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

  test 'CREATE should not charge when the request cannot be logged' do
    charge = stub_request(:post, 'https://sandbox.espago.com/api/charges')
    failure = -> { raise ActiveRecord::StatementInvalid, 'database is locked' }
    ::Request.set_callback(:create, :before, failure)

    assert_raises(ActiveRecord::StatementInvalid) do
      post payments_path, params: {
        order_number:   order.public_id,
        payment_method: 'iframe',
        card_token:     'cc_a34spW543uXnlCFSO',
      }
    end
    assert_not_requested charge
  ensure
    ::Request.skip_callback(:create, :before, failure)
  end

  test 'CREATE should charge a saved card through its espago client' do
    card = user.cards.first #: as !nil
    VCR.use_cassette('CREATE should charge a saved card through its espago client') do
      post payments_path, params: {
        order_number:   order.public_id,
        payment_method: card.public_id,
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
    assert_equal 'saved_card', payment.payment_method
    assert_equal 'elavon_cc', payment.espago_channel
    assert payment.espago_charge_id
    assert payment.espago_client_id
    assert_equal %w[create_charge], payment.requests.map(&:action)
    assert_nil payment.cof
  end

  test 'CREATE should not charge a card of another user' do
    charge = stub_request(:post, 'https://sandbox.espago.com/api/charges')
    card = f.card(:create, espago_client_id: 'cli_another_user')

    assert_no_difference -> { ::Payment.count } do
      post payments_path, params: {
        order_number:   order.public_id,
        payment_method: card.public_id,
      }
    end

    assert_payment_error
    assert_not_requested charge
  end

  test 'CREATE should not charge an expired card' do
    charge = stub_request(:post, 'https://sandbox.espago.com/api/charges')
    card = f.card(:create, user:, year: 1.month.ago.year, month: 1.month.ago.month)

    post payments_path, params: { order_number: order.public_id, payment_method: card.public_id }

    assert_redirected_to account_path
    assert_equal 'This card has expired!', flash[:alert]
    assert_equal 0, ::Payment.count
    assert_not_requested charge
  end

  test 'CREATE should not pay for an order of another user' do
    register = stub_request(:post, 'https://sandbox.espago.com/api/secure_web_page_register')

    assert_no_difference -> { ::Payment.count } do
      post payments_path, params: {
        order_number:   f.order(:create).public_id,
        payment_method: 'secure_web_page',
      }
    end

    assert_payment_error
    assert_not_requested register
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
    assert payment.espago_charge_id
    assert payment.espago_client_id
    assert_equal %w[register_web_page], payment.requests.map(&:action)
    assert_equal 'storing', payment.cof
  end

  test 'CREATE should not save a card from a wallet or a saved card' do
    stub_request(:post, 'https://start.espago.com/api/apple_pay_token').to_return(status: 201, body: { json: 'token' }.to_json)
    stub_request(:post, 'https://sandbox.espago.com/api/charges')
      .to_return(status: 201, body: { id: 'pay_1', state: 'tds_redirected', redirect_url: 'https://sandbox.espago.com/3ds' }.to_json)
    card = user.cards.first #: as !nil

    ['apple_pay', card.public_id].each do |payment_method|
      order = f.order(:create, user:)
      post payments_path, params: { order_number: order.public_id, payment_method:, cof: 'storing' }

      assert_nil order.payments.sole.cof
    end
    assert_requested(:post, 'https://sandbox.espago.com/api/charges', times: 2) { |req| !JSON.parse(req.body).key?('cof') }
  end

  test 'CREATE should leave a direct charge unconfirmed when Espago does not answer in time' do
    stub_request(:post, 'https://sandbox.espago.com/api/charges').to_raise(Net::ReadTimeout)
    stub_request(:get, %r{/api/charges/external_id/pay_}).to_return(status: 404)

    post payments_path, params: {
      order_number:   order.public_id,
      payment_method: 'iframe',
      card_token:     'cc_a34spW543uXnlCFSO',
    }
    payment = ::Payment.first #: as !nil

    assert_redirected_to order_path(order)
    assert_equal 'We are experiencing an issue with your payment!', flash[:alert]
    assert_equal 'unconfirmed', payment.state
    assert_equal 'Payment in Progress', order.reload.state

    assert_equal %w[create_charge find_charge], payment.requests.map(&:action)

    response = payment.requests.create_charge.sole.response #: as !nil
    assert_nil response.http_status
    assert_equal 'timeout', response.http_error
    assert_nil response.raw_body
    assert_nil response.body
    assert_equal 'timeout', response.state
  end

  test 'CREATE should find the charge by its external_id when Espago does not answer in time' do
    stub_request(:post, 'https://sandbox.espago.com/api/charges').to_raise(Net::ReadTimeout)
    stub_request(:get, %r{/api/charges/external_id/pay_}).to_return(status: 200, body: { id: 'pay_1', state: 'executed' }.to_json)

    post payments_path, params: {
      order_number:   order.public_id,
      payment_method: 'iframe',
      card_token:     'cc_a34spW543uXnlCFSO',
    }
    payment = ::Payment.first #: as !nil

    assert_requested(:post, 'https://sandbox.espago.com/api/charges') { |req| JSON.parse(req.body)['external_id'] == payment.public_id }
    assert_requested(:get, "https://sandbox.espago.com/api/charges/external_id/#{payment.public_id}")
    assert_equal 'Payment successful!', flash[:notice]
    assert_equal 'executed', payment.state
    assert_equal 'pay_1', payment.espago_charge_id
    assert_equal 'Shipped', order.reload.state
  end

  test 'CREATE should refuse the payment when Espago does not answer before sending the customer to a page' do
    stub_request(:post, 'https://sandbox.espago.com/api/secure_web_page_register').to_timeout
    stub_request(:post, 'https://sandbox.espago.com/api/charges/init').to_return(status: 502)

    %w[secure_web_page iframe3].each do |payment_method|
      order = f.order(:create, user:)
      post payments_path, params: { order_number: order.public_id, payment_method: }

      assert_redirected_to order_path(order)
      assert_equal "We couldn't start your payment. Please try again!", flash[:alert]
      assert_equal 'refused', order.payments.sole.state
      assert_equal 'Unpaid', order.reload.state
    end
  end

  test 'CREATE should refuse the payment when Espago refuses the request' do
    errors = '{"errors":[{"code":"card:blank","message":"Card can\'t be blank","param":"card","type":"card_error"}]}'
    stub_request(:post, 'https://sandbox.espago.com/api/charges').to_return(status: 422, body: errors)

    post payments_path, params: {
      order_number:   order.public_id,
      payment_method: 'iframe',
      card_token:     'cc_a34spW543uXnlCFSO',
    }
    payment = ::Payment.first #: as !nil

    assert_redirected_to order_path(order)
    assert_equal "We couldn't start your payment. Please try again!", flash[:alert]
    assert_equal 'refused', payment.state
    assert_equal 'Unpaid', order.reload.state

    response = payment.responses.sole
    assert_equal 422, response.http_status
    assert_equal 'client_error', response.http_error
    assert_equal errors, response.raw_body
    assert_nil response.body
    assert_equal 'client_error', response.state
  end

  test 'CREATE should raise redirect_to account_path and show alert when payment_method not provided' do
    post payments_path, params: {
      order_number: order.public_id,
    }

    assert_redirected_to account_path
    assert_equal 'We are experiencing an issue with your payment!', flash[:alert]
  end

  test 'CREATE should not start a payment with a payment method it does not know' do
    card = user.cards.first #: as !nil

    ['saved_card', 'blik', card.espago_client_id].each do |payment_method|
      post payments_path, params: { order_number: order.public_id, payment_method: }

      assert_payment_error
    end
    assert_equal 0, ::Payment.count
  end

  test 'CREATE should raise redirect_to account_path and show alert when payment_number not provided' do
    post payments_path, params: {
      payment_method: 'secure_web_page',
    }

    assert_redirected_to account_path
    assert_equal 'We are experiencing an issue with your payment!', flash[:alert]
  end

  test 'SHOW should list requests and back requests in the order they happened' do
    payment = f.payment(:create, state: 'refunded', order:)
    log(payment, :register_web_page, 5.minutes.ago, body: { state: 'new' }, http_status: 201)
    payment.responses.create!(raw_body: { state: 'executed' }.to_json, created_at: 4.minutes.ago)
    log(payment, :check_charge, 3.minutes.ago, http_error: 'timeout')
    log(
      payment,
      :refund_charge,
      2.minutes.ago,
      body:        { state: 'executed', currency: 'PLN', last_refund: { amount: '10.00', state: 'rejected' } },
      http_status: 201,
    )
    payment.requests.create!(action: :check_charge, http_method: 'get', path: 'api/charges/pay_1', created_at: 1.minute.ago)

    get payment_path(payment)

    assert_response :success
    rows = css_select('.payment-history-entry summary').map { |row| row.css('> span').drop(1).map { |cell| cell.text.strip } }
    assert_equal(
      [
        ['Register web page', '201', 'New', ''],
        ['Back request', '', 'Executed', ''],
        ['Check charge', 'No response', 'Timeout', ''],
        ['Refund charge', '201', 'Executed', 'Refund 10.00 PLN: rejected'],
        ['Check charge', 'No response', '', ''],
      ], rows,
    )
    assert_select '.payment-history-entry summary.text-body-secondary', count: 2
  end

  test 'SHOW should pretty-print JSON bodies and show other bodies as they are' do
    payment = f.payment(:create, order:)
    request = payment.requests.create!(action: :create_charge, http_method: 'post', path: 'api/charges', raw_body: '{"amount":"10.00"}')
    payment.responses.create!(request:, http_status: 502, http_error: 'server_error', raw_body: '<h1>Bad Gateway</h1>')

    get payment_path(payment)

    assert_response :success
    assert_select '.payment-history-entry code', text: 'POST api/charges'
    assert_equal ["{\n  \"amount\": \"10.00\"\n}", '<h1>Bad Gateway</h1>'], css_select('.payment-history-entry pre').map(&:text)
  end

  test 'SHOW should say when nothing was sent yet' do
    get payment_path(f.payment(:create, order:))

    assert_response :success
    assert_select 'p', text: 'No requests yet'
  end

  test 'SHOW should not show a payment of another user' do
    get payment_path(f.payment(:create))

    assert_payment_error
  end

  test 'IFRAME3 should show the iframe3 page to the owner of the payment' do
    get iframe3_payment_path(f.payment(:create, order:, espago_charge_id: 'pay_1'))

    assert_response :success
    assert_select '.iframe3'
  end

  test 'IFRAME3 should not show the iframe3 page of a payment of another user' do
    get iframe3_payment_path(f.payment(:create, espago_charge_id: 'pay_1'))

    assert_payment_error
  end

  test 'IFRAME3_CALLBACK should check the payment and redirect its owner to the order' do
    payment = f.payment(:create, order:, espago_charge_id: 'pay_1')
    stub_check(state: 'executed')

    post iframe3_callback_payments_path, params: { espago_charge_id: 'pay_1' }

    assert_redirected_to order_path(order)
    assert_equal 'Payment successful!', flash[:notice]
    assert_equal 'executed', payment.reload.state
  end

  test 'IFRAME3_CALLBACK should not check a payment of another user' do
    f.payment(:create, espago_charge_id: 'pay_1')
    check = stub_check(state: 'executed')

    post iframe3_callback_payments_path, params: { espago_charge_id: 'pay_1' }

    assert_payment_error
    assert_not_requested check
  end

  test 'SUCCESS should check the payment and redirect its owner to the order' do
    payment = f.payment(:create, order:, espago_charge_id: 'pay_1')
    stub_check(state: 'executed')

    get success_payment_path(payment)

    assert_redirected_to order_path(order)
    assert_equal 'Payment successful!', flash[:notice]
    assert_equal 'executed', payment.reload.state
  end

  test 'PENDING should check the payment and redirect its owner to the order' do
    payment = f.payment(:create, order:, espago_charge_id: 'pay_1')
    stub_check(state: 'tds_redirected')

    get pending_payment_path(payment)

    assert_redirected_to order_path(order)
    assert_equal 'Payment is being processed!', flash[:alert]
    assert_equal 'tds_redirected', payment.reload.state
  end

  test 'REJECTED should check the payment and redirect its owner to the order' do
    payment = f.payment(:create, order:, espago_charge_id: 'pay_1')
    stub_check(state: 'rejected')

    get rejected_payment_path(payment)

    assert_redirected_to order_path(order)
    assert_equal 'Payment rejected!', flash[:alert]
    assert_equal 'rejected', payment.reload.state
  end

  test 'SUCCESS, PENDING and REJECTED should not check a payment of another user' do
    payment = f.payment(:create, espago_charge_id: 'pay_1')
    check = stub_check(state: 'executed')

    [success_payment_path(payment), pending_payment_path(payment), rejected_payment_path(payment)].each do |path|
      get path

      assert_payment_error
    end
    assert_not_requested check
  end

  test 'SUCCESS should say what Espago says, whatever page the customer came back through' do
    payment = f.payment(:create, order:, espago_charge_id: 'pay_1')
    stub_check(state: 'rejected')

    get success_payment_path(payment)

    assert_equal 'Payment rejected!', flash[:alert]
  end

  test 'SUCCESS should not change the state of the payment when the check fails' do
    payment = f.payment(:create, :executed, order:, espago_charge_id: 'pay_1')

    [{ status: 404 }, { status: 500 }].each do |answer|
      stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_1').to_return(**answer)
      get success_payment_path(payment)

      assert_equal 'executed', payment.reload.state
      assert_equal 'Preparing for Shipment', order.reload.state
    end
  end

  test 'SUCCESS should save the card of a storing payment once' do
    payment = f.payment(:create, order:, espago_charge_id: 'pay_1', cof: :storing)
    card = { last4: '0006', company: 'VI', first_name: 'Jan', last_name: 'Kowalski', month: 1, year: 2030 }
    stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_1')
      .to_return(status: 200, body: { id: 'pay_1', state: 'executed', client: 'cli_new', card: }.to_json)

    assert_difference -> { user.cards.count }, 1 do
      2.times { get success_payment_path(payment) }
    end
    assert_equal 'cli_new', payment.reload.card&.espago_client_id
  end

  test 'SUCCESS should move a Saved Card to the new client when the same card is saved again' do
    saved = user.cards.sole
    old_client = saved.espago_client_id
    payment = f.payment(:create, order:, espago_charge_id: 'pay_1', cof: :storing)
    card = { card_identifier: saved.card_identifier, last4: '0006', company: 'VI', first_name: 'Jan', last_name: 'Kowalski', month: 2, year: 2031 }
    stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_1')
      .to_return(status: 200, body: { id: 'pay_1', state: 'executed', client: 'cli_new', card: }.to_json)

    assert_no_difference -> { Card.count } do
      assert_enqueued_with(job: DeleteEspagoClientJob, args: [old_client]) do
        get success_payment_path(payment)
      end
    end

    saved.reload
    assert_equal 'cli_new', saved.espago_client_id
    assert_equal [2, 2031], [saved.month, saved.year]
    assert_equal saved, payment.reload.card
  end

  test 'SUCCESS should not move a Saved Card of another user that has the same card' do
    others = f.card(:create)
    payment = f.payment(:create, order:, espago_charge_id: 'pay_1', cof: :storing)
    card = { card_identifier: others.card_identifier, last4: '0006', company: 'VI', month: 1, year: 2030 }
    stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_1')
      .to_return(status: 200, body: { id: 'pay_1', state: 'executed', client: 'cli_new', card: }.to_json)
    user.cards.destroy_all

    get success_payment_path(payment)

    assert_equal 'cli_new', user.cards.reload.sole.espago_client_id
    assert_equal others.espago_client_id, others.reload.espago_client_id
    assert_no_enqueued_jobs only: DeleteEspagoClientJob
  end

  test 'SUCCESS should link a payment with a Saved Card to that card and keep its client' do
    saved = user.cards.sole
    payment = f.payment(:create, order:, espago_charge_id: 'pay_1', payment_method: 'saved_card')
    card = { card_identifier: saved.card_identifier, last4: '0006', company: 'VI', month: 1, year: 2030 }
    stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_1')
      .to_return(status: 200, body: { id: 'pay_1', state: 'executed', client: saved.espago_client_id, card: }.to_json)

    get success_payment_path(payment)

    assert_equal saved, payment.reload.card
    assert_no_enqueued_jobs only: DeleteEspagoClientJob
  end

  test 'SUCCESS should record a paid payment and save a card that carries no name' do
    payment = f.payment(:create, order:, espago_charge_id: 'pay_1', cof: :storing)
    card = { last4: '0006', company: 'VI', first_name: nil, last_name: nil, month: 1, year: 2030 }
    stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_1')
      .to_return(status: 200, body: { id: 'pay_1', state: 'executed', client: 'cli_new', card: }.to_json)

    get success_payment_path(payment)

    assert_equal 'Payment successful!', flash[:notice]
    assert_equal 'executed', payment.reload.state
    assert_nil payment.card&.first_name
    assert_equal 'cli_new', payment.card&.espago_client_id
  end

  test 'SUCCESS should record a paid payment even when its card cannot be saved' do
    payment = f.payment(:create, order:, espago_charge_id: 'pay_1', cof: :storing)
    stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_1')
      .to_return(status: 200, body: { id: 'pay_1', state: 'executed', client: 'cli_new', card: { last4: '0006' } }.to_json)

    assert_no_difference -> { Card.count } do
      get success_payment_path(payment)
    end

    assert_equal 'Payment successful!', flash[:notice]
    assert_equal 'executed', payment.reload.state
  end

  test 'REVERSE should reverse payment' do
    reversable_payment = f.payment(:create, :executed, espago_charge_id: 'pay_a34umN5BSYK2nMN-', order:)
    VCR.use_cassette('REVERSE should reverse payment') do
      post reverse_payment_path(reversable_payment)
    end
    assert_response :redirect
    assert_includes response.location, 'http://www.example.com/orders/order_'

    assert_requested(:delete, 'https://sandbox.espago.com/api/charges/pay_a34umN5BSYK2nMN-', times: 1)

    reversable_payment.reload
    assert_equal 'reversed', reversable_payment.state
    assert_equal 'Cancelled', order.reload.state
    assert_equal 'Cancellation successful!', flash[:notice]

    request = reversable_payment.requests.reverse_charge.sole
    assert_equal 'delete', request.http_method
    assert_equal 'api/charges/pay_a34umN5BSYK2nMN-', request.path
    assert_nil request.raw_body
    assert_equal 'reversed', request.response&.state
    assert_equal %w[reverse_charge check_charge], reversable_payment.requests.map(&:action)
  end

  test 'REVERSE should redirect_to account_path and show alert when payment is not reversable' do
    reversable_payment = f.payment(:create, order:)
    post reverse_payment_path(reversable_payment)

    assert_redirected_to account_path
    assert_equal 'We are experiencing an issue with your payment!', flash[:alert]
  end

  test 'REVERSE should not reverse a settled payment' do
    payment = f.payment(:create, :settled, order:, espago_charge_id: 'pay_1')
    post reverse_payment_path(payment)

    assert_payment_error
  end

  test 'REVERSE should find the order shipped when Espago settled the charge in the meantime' do
    payment = f.payment(:create, :executed, order:, espago_charge_id: 'pay_1')
    stub_request(:delete, 'https://sandbox.espago.com/api/charges/pay_1').to_return(status: 422)
    stub_check(state: 'executed')

    post reverse_payment_path(payment)

    assert_equal 'Cancellation rejected!', flash[:alert]
    assert_predicate payment.reload, :settled?
    assert_equal 'Shipped', order.reload.state
  end

  test 'REVERSE should leave the payment executed when Espago does not answer' do
    payment = f.payment(:create, :executed, order:, espago_charge_id: 'pay_1')
    stub_request(:delete, 'https://sandbox.espago.com/api/charges/pay_1').to_timeout
    stub_check(state: 'executed', reversable: true)

    post reverse_payment_path(payment)

    assert_redirected_to order_path(order)
    assert_equal 'We are experiencing an issue with your cancellation!', flash[:alert]
    assert_equal 'executed', payment.reload.state
    assert_equal 'Preparing for Shipment', order.reload.state
  end

  test 'REVERSE should notice a reversal that went through without an answer' do
    payment = f.payment(:create, :executed, order:, espago_charge_id: 'pay_1')
    stub_request(:delete, 'https://sandbox.espago.com/api/charges/pay_1').to_timeout
    stub_check(state: 'reversed')

    post reverse_payment_path(payment)

    assert_equal 'Cancellation successful!', flash[:notice]
    assert_equal 'reversed', payment.reload.state
  end

  test 'REVERSE should not reverse a payment of another user' do
    payment = f.payment(:create, :executed, espago_charge_id: 'pay_1')
    reverse = stub_request(:delete, 'https://sandbox.espago.com/api/charges/pay_1')

    post reverse_payment_path(payment)

    assert_payment_error
    assert_not_requested reverse
    assert_equal 'executed', payment.reload.state
  end

  test 'REFUND should refund payment' do
    refundable_payment = f.payment(:create, :settled, espago_charge_id: 'pay_a29zMWhroJ8j9BZv', order:)
    VCR.use_cassette('REFUND should refund payment') do
      post refund_payment_path(refundable_payment)
    end

    assert_response :redirect
    assert_includes response.location, 'http://www.example.com/orders/order_'

    assert_requested(:post, 'https://sandbox.espago.com/api/charges/pay_a29zMWhroJ8j9BZv/refund', times: 1)

    refundable_payment.reload
    assert_equal 'refunded', refundable_payment.state
    assert_equal 'Returned', order.reload.state
    assert_equal 'Return successful!', flash[:notice]

    request = refundable_payment.requests.refund_charge.sole
    assert_equal 'post', request.http_method
    assert_equal 'api/charges/pay_a29zMWhroJ8j9BZv/refund', request.path
    assert_nil request.raw_body

    response = request.response #: as !nil
    assert_equal 201, response.http_status
    assert_equal 'refunded', response.state
    assert_equal 'executed', response.body&.last_refund&.state
    assert_equal %w[refund_charge check_charge], refundable_payment.requests.map(&:action)
  end

  test 'REFUND should redirect_to account_path and show alert when payment is not settled' do
    post refund_payment_path(f.payment(:create, :executed, order:, espago_charge_id: 'pay_1'))

    assert_payment_error
  end

  test 'REFUND should leave the payment settled when Espago rejects the refund' do
    payment = f.payment(:create, :settled, order:, espago_charge_id: 'pay_1')
    stub_request(:post, 'https://sandbox.espago.com/api/charges/pay_1/refund')
      .to_return(status: 201, body: { id: 'pay_1', state: 'executed', last_refund: { state: 'rejected' } }.to_json)
    stub_check(state: 'executed')

    post refund_payment_path(payment)

    assert_redirected_to order_path(order)
    assert_equal 'Return rejected!', flash[:alert]
    assert_predicate payment.reload, :refundable?
    assert_predicate order.reload, :returnable?
  end

  test 'REFUND should offer a cancellation again when Espago has not settled the charge after all' do
    payment = f.payment(:create, :settled, order:, espago_charge_id: 'pay_1')
    stub_request(:post, 'https://sandbox.espago.com/api/charges/pay_1/refund').to_return(status: 422)
    stub_check(state: 'executed', reversable: true)

    post refund_payment_path(payment)

    assert_equal 'Return rejected!', flash[:alert]
    assert_predicate payment.reload, :reversable?
    assert_predicate order.reload, :cancellable?
  end

  test 'REFUND should not refund a payment of another user' do
    payment = f.payment(:create, :settled, espago_charge_id: 'pay_1')
    refund = stub_request(:post, 'https://sandbox.espago.com/api/charges/pay_1/refund')

    post refund_payment_path(payment)

    assert_payment_error
    assert_not_requested refund
    assert_equal 'executed', payment.reload.state
  end

  private

  #: -> void
  def assert_payment_error
    assert_redirected_to account_path
    assert_equal 'We are experiencing an issue with your payment!', flash[:alert]
  end

  #: (state: String, ?reversable: bool?) -> WebMock::RequestStub
  def stub_check(state:, reversable: nil)
    stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_1')
      .to_return(status: 200, body: { id: 'pay_1', state:, reversable: }.compact.to_json)
  end

  #: (::Payment payment, Symbol action, ActiveSupport::TimeWithZone created_at, ?body: Hash[Symbol, untyped]?, ?http_status: Integer?, ?http_error: String?) -> void
  def log(payment, action, created_at, body: nil, http_status: nil, http_error: nil)
    request = payment.requests.create!(action:, http_method: 'post', path: 'api/charges', created_at:)
    payment.responses.create!(request:, http_status:, http_error:, raw_body: body&.to_json, created_at:)
  end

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
