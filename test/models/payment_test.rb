# frozen_string_literal: true
# typed: strict

require 'test_helper'

class PaymentTest < ActiveSupport::TestCase
  test 'a payment should be reversable for an hour after it was executed, and refundable from then on' do
    payment = f.payment(:create, :executed)

    assert_predicate payment, :reversable?
    assert_not_predicate payment, :refundable?

    travel 61.minutes do
      payment.touch

      assert_not_predicate payment, :reversable?
      assert_predicate payment, :refundable?
    end
  end

  test 'a payment that was given back or not executed should be neither reversable nor refundable' do
    %w[new rejected reversed refunded unconfirmed].each do |state|
      payment = f.payment(:create, state:, executed_at: 2.hours.ago)

      assert_not_predicate payment, :reversable?
      assert_not_predicate payment, :refundable?
    end
  end
end
