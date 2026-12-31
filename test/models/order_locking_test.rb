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

    # @override
    #: -> Array[::OrderItem]
    def returnable_items
      returnable_items = super
      sleep 0.2
      returnable_items
    end
  end

  # Every thread needs its own database connection, which the transaction around a test would take away.
  self.use_transactional_tests = false

  teardown { DatabaseCleaner.clean_with(:deletion) }

  test 'two requests at the same moment should start only one payment' do
    order_id = f.order(:create).id

    threads = Array.new(2) do
      Thread.new do
        ActiveRecord::Base.connection_pool.with_connection do
          SlowOrder.find(order_id).start_payment(Integration::Iframe.new)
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
        SlowOrder.find(order_id).start_payment(Integration::Iframe.new)
      end
    end

    [cancellation, payment].each(&:join)

    assert_equal Payment.where(order_id:).none?, Order.find(order_id).cancelled?
  end

  test 'two requests at the same moment should return an item only once' do
    order = f.order(:create)
    order_item_ids = [order.order_items.sole.id.to_s]

    threads = Array.new(2) do
      Thread.new do
        ActiveRecord::Base.connection_pool.with_connection do
          # ReturnsController loads the returns before the lock too, so the lock has to load them again.
          SlowOrder.includes(order_items: :returns).find(order.id).start_return(order_item_ids)
        end
      end
    end

    assert_equal 1, threads.filter_map(&:value).size
    assert_equal 1, Return.where(order:).count
  end
end
