# frozen_string_literal: true
# typed: strict

require 'test_helper'

class OrderLockingTest < ActiveSupport::TestCase
  # Every thread needs its own database connection, which the transaction around a test would take away.
  self.use_transactional_tests = false

  teardown { User.destroy_all }

  test 'two requests at the same moment should start only one payment' do
    order_id = f.order(:create).id

    threads = Array.new(2) do
      Thread.new do
        ActiveRecord::Base.connection_pool.with_connection do
          order = Order.find(order_id)
          order.define_singleton_method(:payable?) { super().tap { sleep 0.2 } }
          order.start_payment(amount: 10, payment_method: :iframe, kind: :sale)
        end
      end
    end

    assert_equal 1, threads.filter_map(&:value).size
    assert_equal 1, Payment.where(order_id:).count
  end
end
