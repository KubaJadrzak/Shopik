# frozen_string_literal: true
# typed: strict

require 'test_helper'

class ResignPaymentJobTest < ActiveJob::TestCase
  test 'resign payment in awaiting state and last updated more than 1 hour ago' do
    payment = f.payment(:create, state: 'new', updated_at: 1.day.ago)

    ResignPaymentJob.perform_now

    payment.reload

    assert_equal 'resigned', payment.state
  end

  test 'does not resign payment which was updated less than 1 hour ago' do
    payment = f.payment(:create, state: 'new', updated_at: Time.current)

    ResignPaymentJob.perform_now

    payment.reload

    assert_equal 'new', payment.state
  end
end
