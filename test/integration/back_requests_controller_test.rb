# frozen_string_literal: true
# typed: strict

require 'test_helper'

class BackRequestsControllerTest < ActionDispatch::IntegrationTest
  test 'RECEIVE should update the payment and its order from the charge Espago posted' do
    payment = f.payment(:create, state: 'new')
    charge = {
      id:          'pay_9d0vezjGTyA9iUYd',
      description: payment.public_id,
      amount:      '10.00',
      currency:    'PLN',
      state:       'executed',
      created_at:  1_765_831_436,
    }.to_json

    post back_request_path, params: charge, headers: headers

    assert_response :no_content
    payment.reload
    assert_equal 'executed', payment.state
    assert_equal 'pay_9d0vezjGTyA9iUYd', payment.espago_payment_id
    assert_equal 'Preparing for Shipment', payment.order&.state

    response = payment.responses.sole
    assert_nil response.request
    assert_nil response.http_status
    assert_equal charge, response.raw_body
    assert_equal 'executed', response.state
  end

  test 'RECEIVE should log a body with non-ASCII characters' do
    payment = f.payment(:create, state: 'new')
    charge = { id: 'pay_1', description: payment.public_id, state: 'executed', card: { first_name: 'Łukasz' } }.to_json

    post back_request_path, params: charge.dup, headers: headers

    assert_response :no_content
    response = payment.responses.sole
    assert_equal charge, response.raw_body
    assert_equal 'Łukasz', response.body&.card&.first_name
  end

  test 'RECEIVE should answer 400 when the body is not a charge' do
    post back_request_path, params: '[]', headers: headers

    assert_response :bad_request
  end

  test 'RECEIVE should answer 401 without Espago credentials' do
    post back_request_path, params: '{}', headers: { 'Content-Type' => 'application/json' }

    assert_response :unauthorized
  end

  private

  #: -> Hash[String, String]
  def headers
    credentials = ActionController::HttpAuthentication::Basic.encode_credentials(
      Rails.application.credentials.dig(:espago, :login_basic_auth),
      Rails.application.credentials.dig(:espago, :password_basic_auth),
    )

    { 'Authorization' => credentials, 'Content-Type' => 'application/json' }
  end
end
