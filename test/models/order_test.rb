# frozen_string_literal: true
# typed: strict

require 'test_helper'

class OrderTest < ActiveSupport::TestCase
  test 'state should come from all payments, and a successful one should win' do
    {
      []                    => 'Unpaid',
      %w[rejected refused]  => 'Unpaid',
      ['discarded']         => 'Unpaid',
      %w[rejected new]      => 'Payment in Progress',
      ['unconfirmed']       => 'Payment in Progress',
      ['executed']          => 'Preparing for Shipment',
      %w[executed rejected] => 'Preparing for Shipment',
      %w[rejected executed] => 'Preparing for Shipment',
      %w[rejected reversed] => 'Cancelled',
      %w[refunded rejected] => 'Returned',
    }.each do |payment_states, state|
      assert_equal state, order_with_payments(payment_states).state, "payments: #{payment_states}"
    end
  end

  test 'a paid order should ship when Espago settles its payment and be delivered a day later' do
    order = order_with_payments(['executed'])
    payment = order.executed_payment #: as !nil

    assert_equal 'Preparing for Shipment', order.state

    travel_to Time.zone.local(2027, 3, 1, 23, 0) do
      payment.update!(settled_at: Time.current)
      assert_equal 'Shipped', order.state

      travel 1.day - 1.second
      assert_equal 'Shipped', order.state

      travel 1.second
      assert_equal 'Delivered', order.state
      assert_equal Time.zone.local(2027, 3, 2, 23, 0), order.delivered_at
    end
  end

  test 'a cancelled order should stay cancelled and not be paid for' do
    order = order_with_payments(%w[rejected new])
    order.update!(cancelled_at: Time.current)

    assert_equal 'Cancelled', order.state
    assert_not_predicate order, :payable?
    assert_not_predicate order, :retryable?
  end

  test 'an order should be payable only when every payment failed' do
    assert_predicate order_with_payments([]), :payable?
    assert_predicate order_with_payments(%w[rejected refused]), :payable?

    (EspagoClient::Model::Charge::STATES - EspagoClient::Model::Charge::DECLINED_STATES + %w[unconfirmed state_added_later]).each do |state|
      assert_not_predicate order_with_payments([state]), :payable?, state
    end
  end

  test 'touching a payment should refresh the order page' do
    order = order_with_payments(['new'])
    order.update_columns(updated_at: 1.day.ago)

    order.payments.sole.update!(state: 'executed')

    assert_operator order.reload.updated_at, :>, 1.minute.ago
  end

  private

  #: (Array[String]) -> Order
  def order_with_payments(states)
    order = f.order(:create)
    states.each_with_index do |state, index|
      f.payment(:build, order:, state:, created_at: index.minutes.from_now).save!(validate: false)
    end
    order.reload
  end
end
