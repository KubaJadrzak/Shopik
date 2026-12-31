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
    }.each do |payment_states, order_state|
      order = f.order(:create)
      payment_states.each_with_index do |state, index|
        f.payment(:create, order:, state:, created_at: index.minutes.from_now)
      end

      assert_equal order_state, order.reload.state, "payments: #{payment_states}"
    end
  end

  test 'a paid order should ship when Espago settles its payment and be delivered a day later' do
    order = f.order(:create)
    payment = f.payment(:create, :executed, order:)

    assert_equal 'Preparing for Shipment', order.reload.state

    travel_to Time.zone.local(2027, 3, 1, 23, 0) do
      payment.update!(settled_at: Time.current)
      assert_equal 'Shipped', order.reload.state

      travel 1.day - 1.second
      assert_equal 'Shipped', order.state

      travel 1.second
      assert_equal 'Delivered', order.state
      assert_equal Time.zone.local(2027, 3, 2, 23, 0), order.delivered_at
    end
  end

  test 'a cancelled order should stay cancelled and not be paid for' do
    order = f.order(:create, cancelled_at: Time.current)
    f.payment(:create, order:, state: 'rejected')
    f.payment(:create, order:, state: 'new')

    assert_equal 'Cancelled', order.reload.state
    assert_not_predicate order, :accepts_payment?
    assert_not_predicate order, :payable?
  end

  test 'an order should accept a payment only when every earlier one failed' do
    order = f.order(:create)
    assert_predicate order, :accepts_payment?

    f.payment(:create, order:, state: 'rejected')
    f.payment(:create, order:, state: 'refused')
    assert_predicate order.reload, :accepts_payment?

    (EspagoClient::Model::Charge::STATES - EspagoClient::Model::Charge::DECLINED_STATES + %w[unconfirmed state_added_later]).each do |state|
      order = f.payment(:create, state:).order #: as !nil

      assert_not_predicate order.reload, :accepts_payment?, state
    end
  end

  test 'touching a payment should refresh the order page' do
    order = f.order(:create)
    payment = f.payment(:create, order:, state: 'new')
    order.update_columns(updated_at: 1.day.ago)

    payment.update!(state: 'executed')

    assert_operator order.reload.updated_at, :>, 1.minute.ago
  end
end
