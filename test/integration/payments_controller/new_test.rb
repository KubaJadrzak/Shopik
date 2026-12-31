# typed: strict
# frozen_string_literal: true

require 'test_helper'

module PaymentsControllerTest
  class NewTest < ActionDispatch::IntegrationTest
    include Devise::Test::IntegrationHelpers

    setup do
      @user = f.user(:create) #: User
      @card = f.card(:create, user: @user) #: Card
      @order = f.order(:create, user: @user) #: Order
      sign_in @user
    end

    test 'NEW should give every card radio its own id and label' do
      other_card = f.card(:create, user: @user)

      get new_payment_path(order_number: @order.public_id)

      assert_response :success
      [@card, other_card].each do |card|
        assert_select 'input[type=radio][id=?][value=?]', card.public_id, card.public_id, count: 1
        assert_select 'label[for=?]', card.public_id, count: 1
      end
      assert_select 'label[for=iframe]', text: 'iFrame (legacy)', count: 1
      assert_select '#espago_form input[type=checkbox][name=save_card][value=true]', count: 1
      assert_select '#espago_form button[type=submit]', text: 'Pay', count: 1
    end

    test 'NEW should give each wallet sheet a form that pays for the order with that wallet' do
      get new_payment_path(order_number: @order.public_id)

      assert_select "#googlePayModal form[method=post][action='#{payments_path}']", count: 1 do
        assert_select 'input[name=order_number][value=?]', @order.public_id, count: 1
        assert_select 'input[name=integration][value=google_pay]', count: 1
        assert_select 'button[type=submit][data-turbo=false]', text: 'Continue', count: 1
      end
      assert_select "#applePayModal form[method=post][action='#{payments_path}']", count: 1 do
        assert_select 'input[name=order_number][value=?]', @order.public_id, count: 1
        assert_select 'input[name=integration][value=apple_pay]', count: 1
        assert_select 'button[type=submit][data-turbo=false]', text: 'Pay', count: 1
      end
    end

    test 'NEW should run the iFrame against the environment that ESPAGO_BASE_URL names' do
      base_url = ENV.fetch('ESPAGO_BASE_URL')

      { 'https://sandbox.espago.com' => 'false', 'https://live.example.com' => 'true' }.each do |url, live|
        ENV['ESPAGO_BASE_URL'] = url

        get new_payment_path(order_number: @order.public_id)

        assert_select 'script[data-id=EspagoFrameScript][data-live=?]', live, count: 1
      end
    ensure
      ENV['ESPAGO_BASE_URL'] = base_url
    end

    test 'NEW should show equal order items as one line with their count' do
      hat = f.product(:create, title: 'Hat')
      f.order_item(:create, order: @order, product: hat, price: 5.00)
      f.order_item(:create, order: @order, product: hat, price: 5.00)
      f.order_item(:create, order: @order, product: hat, price: 4.00)

      get new_payment_path(order_number: @order.public_id)

      rows = css_select('table tbody tr').map { |row| row.css('td').map(&:text) }
      assert_equal [['Hat', '5.00 zł', '2', '10.00 zł'], ['Hat', '4.00 zł', '1', '4.00 zł']], rows[1..2]
    end

    test 'NEW should not offer an expired card' do
      expired = f.card(:create, user: @user, year: 1.month.ago.year, month: 1.month.ago.month)

      get new_payment_path(order_number: @order.public_id)

      assert_response :success
      assert_select 'input[type=radio][value^=card_]', count: 1
      assert_select 'input[type=radio][value=?]', expired.public_id, count: 0
    end

    test 'NEW should list the order items at the price they were ordered at' do
      product = f.product(:create, title: 'Hat', price: 15.00)
      @order.order_items.sole.update!(product:, price: 10.00)

      get new_payment_path(order_number: @order.public_id)

      assert_response :success
      rows = css_select('table tbody tr').map { |row| row.css('td').map(&:text) }
      assert_equal [['Hat', '10.00 zł', '1', '10.00 zł'], ['Total', '', '', '10.00 zł']], rows
    end

    test 'NEW should not show the payment page for an order of another user' do
      get new_payment_path(order_number: f.order(:create).public_id)

      assert_redirected_to account_path
      assert_equal 'We are experiencing an issue with your payment!', flash[:alert]
    end

    test 'NEW should go to the order when it already has an unfinished or successful payment' do
      %w[new unconfirmed executed refunded].each do |state|
        order = f.order(:create, user: @user)
        f.payment(:create, order:, state:)

        get new_payment_path(order_number: order.public_id)

        assert_redirected_to order_path(order)
        assert_equal 'This order already has a payment!', flash[:alert]
      end
    end

    test 'NEW should go to the order when it was cancelled' do
      @order.update!(cancelled_at: Time.current)

      get new_payment_path(order_number: @order.public_id)

      assert_redirected_to order_path(@order)
      assert_equal 'This order was cancelled!', flash[:alert]
    end
  end
end
