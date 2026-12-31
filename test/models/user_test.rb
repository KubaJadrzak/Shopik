# frozen_string_literal: true
# typed: strict

require 'test_helper'

class UserTest < ActiveSupport::TestCase
  test 'a destroyed user should leave the orders that were paid for, even when their orders are already loaded' do
    user = f.user(:create)
    paid_order = f.payment(:create, :settled, order: f.order(:create, user:)).order
    f.payment(:create, state: 'rejected', order: f.order(:create, user:))
    user.orders.load

    user.destroy!

    assert_equal [paid_order], Order.all
    assert_nil Order.sole.user
  end
end
