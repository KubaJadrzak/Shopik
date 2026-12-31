# frozen_string_literal: true
# typed: strict

require 'test_helper'

class CheckPaymentsJobTest < ActiveJob::TestCase
  test 'check only the given payments, and only those that can still change' do
    unfinished = f.payment(:create, state: 'new', espago_charge_id: 'pay_1')
    rejected = f.payment(:create, state: 'rejected', espago_charge_id: 'pay_2')
    f.payment(:create, state: 'new', espago_charge_id: 'pay_3')
    stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_1')
      .to_return(status: 200, body: { id: 'pay_1', state: 'executed' }.to_json)

    CheckPaymentsJob.perform_now([unfinished.id, rejected.id])

    assert_equal 'executed', unfinished.reload.state
    assert_equal [unfinished], ::Request.all.map(&:payment)
  end
end
