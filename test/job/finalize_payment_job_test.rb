# frozen_string_literal: true
# typed: strict

require 'test_helper'

class FinalizePaymentJobTest < ActiveJob::TestCase
  test 'finalize payment which is executed and last updated more than 1 day ago' do
    payment = f.payment(:create, state: 'executed', updated_at: 10.days.ago)
    order = payment.order #: as !nil

    FinalizePaymentJob.perform_now

    payment.reload
    order.reload

    assert_equal 'finalized', payment.state
    assert_equal 'Delivered', order.state
  end

  test 'does not finalize payment which was updated less than 1 day ago' do
    payment = f.payment(:create, state: 'executed', updated_at: Time.current)
    order = payment.order #: as !nil

    FinalizePaymentJob.perform_now

    payment.reload
    order.reload

    assert_equal 'executed', payment.state
    assert_equal 'New', order.state
  end
end
