# frozen_string_literal: true
# typed: strict

require 'test_helper'

class UserLockingTest < ActiveSupport::TestCase
  # Waits between reading the cart and clearing it, so that without a lock the other request would order the same products.
  class SlowUser < User
    # @override
    #: -> BigDecimal
    def cart_total_price
      total_price = super
      sleep 0.2
      total_price
    end
  end

  # Every thread needs its own database connection, which the transaction around a test would take away.
  self.use_transactional_tests = false

  teardown { DatabaseCleaner.clean_with(:deletion) }

  test 'two requests at the same moment should place only one order' do
    user = f.user(:create)
    user.cart_products << f.product(:create)

    threads = Array.new(2) do
      Thread.new do
        ActiveRecord::Base.connection_pool.with_connection { SlowUser.find(user.id).place_order }
      end
    end

    assert_equal 1, threads.filter_map(&:value).size
    assert_equal 1, Order.where(user:).count
  end
end
