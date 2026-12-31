# frozen_string_literal: true
# typed: strict

require 'test_helper'

class OrderLockingTest < ActiveSupport::TestCase
  # Waits between checking the order and changing it, so that without a lock the other request would pass the same check.
  class SlowOrder < Order
    # @override
    #: -> bool
    def accepts_payment?
      accepts_payment = super
      sleep 0.2
      accepts_payment
    end
  end

  # Every thread needs its own database connection, which the transaction around a test would take away.
  self.use_transactional_tests = false

  teardown { User.destroy_all }

  test 'two requests at the same moment should start only one payment' do
    order_id = f.order(:create).id

    threads = Array.new(2) do
      Thread.new do
        ActiveRecord::Base.connection_pool.with_connection do
          SlowOrder.find(order_id).start_payment(amount: 10, integration: :iframe, kind: :sale)
        end
      end
    end

    assert_equal 1, threads.filter_map(&:value).size
    assert_equal 1, Payment.where(order_id:).count
  end

  test 'an order should be cancelled or paid for, never both, when the requests come at the same moment' do
    order_id = f.order(:create).id

    cancellation = Thread.new do
      ActiveRecord::Base.connection_pool.with_connection { SlowOrder.find(order_id).cancel }
    end
    payment = Thread.new do
      ActiveRecord::Base.connection_pool.with_connection do
        SlowOrder.find(order_id).start_payment(amount: 10, integration: :iframe, kind: :sale)
      end
    end

    [cancellation, payment].each(&:join)

    assert_equal Payment.where(order_id:).none?, Order.find(order_id).cancelled?
  end
end
