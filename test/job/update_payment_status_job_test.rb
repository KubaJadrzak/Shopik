# frozen_string_literal: true
# typed: strict

require 'test_helper'

class UpdatePaymentStatusJobTest < ActiveJob::TestCase
  test 'update payment status of payment with awaiting state' do
    payment = f.payment(:create, state: 'new', espago_payment_id: 'pay_9d0vezjGTyA9iUYd')
    payable = payment.payable

    VCR.use_cassette('update payment status of payment with awaiting state') do
      UpdatePaymentStatusJob.perform_now
    end

    payment.reload
    payable.reload

    assert_equal 'executed', payment.state
    assert_equal 'Preparing for Shipment', payable.state
  end
end
