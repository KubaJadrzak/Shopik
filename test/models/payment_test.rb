# frozen_string_literal: true
# typed: strict

require 'test_helper'

class PaymentTest < ActiveSupport::TestCase
  test 'a paid payment should be reversable until it is settled, and refundable from then on' do
    payment = f.payment(:create, :executed)

    assert_predicate payment, :reversable?
    assert_not_predicate payment, :refundable?

    payment.update!(settled_at: Time.current)

    assert_not_predicate payment, :reversable?
    assert_predicate payment, :refundable?
  end

  test 'a payment that was given back or not executed should be neither reversable nor refundable' do
    %w[new rejected reversed refunded unconfirmed].each do |state|
      [nil, Time.current].each do |settled_at|
        payment = f.payment(:create, state:, settled_at:)

        assert_not_predicate payment, :reversable?
        assert_not_predicate payment, :refundable?
      end
    end
  end
end
