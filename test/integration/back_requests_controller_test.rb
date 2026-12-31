# frozen_string_literal: true
# typed: strict

require 'test_helper'

class BackRequestsControllerTest < ActionDispatch::IntegrationTest
  setup do
    credentials = ActionController::HttpAuthentication::Basic.encode_credentials(
      Rails.application.credentials.dig(:espago, :login_basic_auth),
      Rails.application.credentials.dig(:espago, :password_basic_auth),
    )
    @headers = { 'Authorization' => credentials, 'Content-Type' => 'application/json' } #: Hash[String, String]
  end

  test 'RECEIVE should refuse credentials without a colon like any other wrong ones' do
    ["Basic #{Base64.strict_encode64('no colon')}", 'Basic', 'Bearer token'].each do |authorization|
      post back_request_path, params: '{}', headers: { 'Authorization' => authorization, 'Content-Type' => 'application/json' }

      assert_response :unauthorized
    end
  end

  test 'RECEIVE should log the back request and ask Espago for the charge' do
    payment = f.payment(:create, state: 'new')
    check = stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_1')
            .to_return(status: 200, body: { id: 'pay_1', state: 'executed' }.to_json)
    charge = {
      id:          'pay_1',
      description: payment.public_id,
      amount:      '10.00',
      currency:    'PLN',
      state:       'executed',
      created_at:  1_765_831_436,
    }.to_json

    post back_request_path, params: charge, headers: @headers

    assert_response :ok
    assert_requested check
    payment.reload
    assert_equal 'executed', payment.state
    assert_equal 'pay_1', payment.espago_charge_id
    assert_equal 'Shipped', payment.order&.state

    response = payment.responses.back_requests.sole
    assert_nil response.http_status
    assert_equal charge, response.raw_body
    assert_equal 'executed', response.state
  end

  test 'RECEIVE should not replace the charge of a payment with another one' do
    payment = f.payment(:create, :executed, espago_charge_id: 'pay_1')
    stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_1')
      .to_return(status: 200, body: { id: 'pay_1', state: 'executed', reversable: true }.to_json)

    post back_request_path, params: { id: 'pay_2', description: payment.public_id, state: 'rejected' }.to_json, headers: @headers

    assert_equal 'pay_1', payment.reload.espago_charge_id
    assert_equal 'executed', payment.state
  end

  test 'RECEIVE should not log a charge of an order whose customer deleted their account' do
    payment = f.payment(:create, :settled, order: f.order(:create, user: nil), espago_charge_id: 'pay_1')

    post back_request_path, params: { id: 'pay_1', description: payment.public_id, state: 'executed' }.to_json, headers: @headers

    assert_response :ok
    assert_equal 0, ::Response.count
  end

  test 'RECEIVE should not write an old state from a late back request' do
    payment = f.payment(:create, :executed, espago_charge_id: 'pay_1')
    stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_1')
      .to_return(status: 200, body: { id: 'pay_1', state: 'executed' }.to_json)

    post back_request_path, params: { id: 'pay_1', description: payment.public_id, state: 'new' }.to_json, headers: @headers

    assert_response :ok
    assert_equal 'executed', payment.reload.state
    assert_equal 'new', payment.responses.back_requests.sole.state
  end

  test 'RECEIVE should keep the state and ask Espago to send it again when Espago does not answer the check' do
    payment = f.payment(:create, state: 'new', espago_charge_id: 'pay_1')
    stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_1').to_timeout

    post back_request_path, params: { id: 'pay_1', description: payment.public_id, state: 'executed' }.to_json, headers: @headers

    assert_response :service_unavailable
    assert_equal 'new', payment.reload.state
  end

  test 'RECEIVE should keep a paid order paid when an older payment is rejected' do
    order = f.order(:create)
    old_payment = f.payment(:create, order:, state: 'resigned', espago_charge_id: 'pay_1')
    f.payment(:create, :executed, order:)
    stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_1')
      .to_return(status: 200, body: { id: 'pay_1', state: 'rejected' }.to_json)

    post back_request_path, params: { id: 'pay_1', description: old_payment.public_id, state: 'rejected' }.to_json, headers: @headers

    assert_equal 'rejected', old_payment.reload.state
    assert_equal 'Preparing for Shipment', order.reload.state
  end

  test 'RECEIVE should log a body with non-ASCII characters' do
    payment = f.payment(:create, state: 'new')
    stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_1')
      .to_return(status: 200, body: { id: 'pay_1', state: 'executed' }.to_json)
    charge = { id: 'pay_1', description: payment.public_id, state: 'executed', card: { first_name: 'Łukasz' } }.to_json

    post back_request_path, params: charge.dup, headers: @headers

    assert_response :ok
    response = payment.responses.back_requests.sole
    assert_equal charge, response.raw_body
    assert_equal 'Łukasz', response.body&.card&.first_name
  end

  test 'RECEIVE should ignore a charge of no known payment' do
    post back_request_path, params: { id: 'pay_1', description: 'something else', state: 'executed' }.to_json, headers: @headers

    assert_response :ok
    assert_equal 0, ::Response.count
  end

  test 'RECEIVE should answer 400 when the body is not a charge' do
    post back_request_path, params: '[]', headers: @headers

    assert_response :bad_request
  end

  test 'RECEIVE should answer 401 without Espago credentials' do
    post back_request_path, params: '{}', headers: { 'Content-Type' => 'application/json' }

    assert_response :unauthorized
  end

  test 'RECEIVE should answer 401 with a wrong login' do
    credentials = ActionController::HttpAuthentication::Basic.encode_credentials(
      'wrong', Rails.application.credentials.dig(:espago, :password_basic_auth),
    )

    post back_request_path, params: '{}', headers: { 'Authorization' => credentials, 'Content-Type' => 'application/json' }

    assert_response :unauthorized
  end

  test 'RECEIVE should answer 401 with a wrong password' do
    credentials = ActionController::HttpAuthentication::Basic.encode_credentials(
      Rails.application.credentials.dig(:espago, :login_basic_auth), 'wrong',
    )

    post back_request_path, params: '{}', headers: { 'Authorization' => credentials, 'Content-Type' => 'application/json' }

    assert_response :unauthorized
  end
end
