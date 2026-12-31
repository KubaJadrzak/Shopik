# frozen_string_literal: true
# typed: strict

require 'test_helper'

class CheckPaymentsAndRefundsJobTest < ActiveJob::TestCase
  test 'update an unfinished payment from its charge' do
    payment = f.payment(:create, state: 'new', espago_charge_id: 'pay_9d0vezjGTyA9iUYd')

    VCR.use_cassette('update an unfinished payment from its charge') do
      CheckPaymentsAndRefundsJob.perform_now
    end

    assert_equal 'executed', payment.reload.state
    assert_equal 'Shipped', payment.order&.state
  end

  test 'keep checking the other payments when the check of one raises' do
    broken = f.payment(:create, state: 'new', espago_charge_id: 'pay_broken', created_at: 1.minute.ago)
    payment = f.payment(:create, state: 'new', espago_charge_id: 'pay_1')
    stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_broken').to_raise(RuntimeError)
    stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_1')
      .to_return(status: 200, body: { id: 'pay_1', state: 'executed' }.to_json)

    CheckPaymentsAndRefundsJob.perform_now

    assert_equal 'new', broken.reload.state
    assert_equal 'executed', payment.reload.state
  end

  test 'look up an unconfirmed payment by its external_id' do
    payment = f.payment(:create, state: 'unconfirmed', integration: 'iframe')
    stub_request(:get, "https://sandbox.espago.com/api/charges/external_id/#{payment.public_id}")
      .to_return(status: 200, body: { id: 'pay_1', state: 'rejected' }.to_json)

    CheckPaymentsAndRefundsJob.perform_now

    assert_equal 'rejected', payment.reload.state
    assert_equal 'pay_1', payment.espago_charge_id
  end

  test 'refuse an unconfirmed payment only when Espago still has no charge after five minutes' do
    recent = f.payment(:create, state: 'unconfirmed', integration: 'iframe', created_at: 4.minutes.ago)
    old = f.payment(:create, state: 'unconfirmed', integration: 'iframe', created_at: 6.minutes.ago)
    stub_request(:get, "https://sandbox.espago.com/api/charges/external_id/#{recent.public_id}").to_return(status: 404)
    stub_request(:get, "https://sandbox.espago.com/api/charges/external_id/#{old.public_id}").to_return(status: 404)

    CheckPaymentsAndRefundsJob.perform_now

    assert_equal 'unconfirmed', recent.reload.state
    assert_equal 'refused', old.reload.state
  end

  test 'do not refuse a payment whose charge a back request brings while Espago is asked for it' do
    payment = f.payment(:create, state: 'unconfirmed', integration: 'iframe', created_at: 6.minutes.ago)
    stub_request(:get, "https://sandbox.espago.com/api/charges/external_id/#{payment.public_id}").to_return do
      Payment.find(payment.id).update!(state: 'executed', espago_charge_id: 'pay_1')
      { status: 404 }
    end

    CheckPaymentsAndRefundsJob.perform_now

    assert_equal 'executed', payment.reload.state
  end

  test 'keep an old payment unconfirmed until Espago says that it has no charge' do
    payment = f.payment(:create, state: 'unconfirmed', integration: 'iframe', created_at: 1.day.ago)
    lookup = stub_request(:get, "https://sandbox.espago.com/api/charges/external_id/#{payment.public_id}")
             .to_timeout.then.to_return({ status: 401 }, { status: 500 })

    3.times { CheckPaymentsAndRefundsJob.perform_now }

    assert_requested lookup, times: 3
    assert_equal 'unconfirmed', payment.reload.state
  end

  test 'refuse an old payment whose customer never got the address of the page' do
    recent = f.payment(:create, state: 'new', created_at: 4.minutes.ago)
    old = f.payment(:create, state: 'new', created_at: 6.minutes.ago)

    CheckPaymentsAndRefundsJob.perform_now

    assert_equal 'new', recent.reload.state
    assert_equal 'refused', old.reload.state
  end

  test 'check a paid payment until Espago settles its charge' do
    payment = f.payment(:create, :executed, espago_charge_id: 'pay_1')
    check = stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_1')
            .to_return(status: 200, body: { id: 'pay_1', state: 'executed', reversable: true }.to_json)
            .then.to_return(status: 200, body: { id: 'pay_1', state: 'executed' }.to_json)

    CheckPaymentsAndRefundsJob.perform_now
    assert_not_predicate payment.reload, :settled?

    travel 5.minutes
    CheckPaymentsAndRefundsJob.perform_now
    assert_predicate payment.reload, :settled?

    travel 5.minutes
    CheckPaymentsAndRefundsJob.perform_now
    assert_requested check, times: 2
  end

  test 'do not check payments that are finished' do
    f.payment(:create, :settled, espago_charge_id: 'pay_1')
    %w[reversed refunded rejected refused].each { |state| f.payment(:create, state:, espago_charge_id: 'pay_1') }

    CheckPaymentsAndRefundsJob.perform_now

    assert_equal 0, ::Request.count
  end

  test 'look up an unconfirmed refund by its external_id' do
    order_return = f.order_return(:create, refund_state: 'unconfirmed')
    payment = f.payment(:create, :settled, order: order_return.order, espago_charge_id: 'pay_1')
    stub_request(:get, "https://sandbox.espago.com/api/charges/pay_1/refunds/external_id/#{order_return.public_id}")
      .to_return(status: 200, body: { id: 'rfd_1', state: 'executed' }.to_json)

    CheckPaymentsAndRefundsJob.perform_now

    assert_equal 'executed', order_return.reload.refund_state
    assert_equal 'rfd_1', order_return.espago_refund_id
    assert_equal %w[find_refund], payment.requests.map(&:action)
  end

  test 'look up a refund that was started but never got an answer saved' do
    order_return = f.order_return(:create, refund_state: 'new')
    f.payment(:create, :settled, order: order_return.order, espago_charge_id: 'pay_1')
    stub_request(:get, "https://sandbox.espago.com/api/charges/pay_1/refunds/external_id/#{order_return.public_id}")
      .to_return(status: 200, body: { id: 'rfd_1', state: 'executed' }.to_json)

    CheckPaymentsAndRefundsJob.perform_now

    assert_equal 'executed', order_return.reload.refund_state
  end

  test 'keep checking the other refunds when the check of one raises' do
    broken = f.order_return(:create, refund_state: 'unconfirmed')
    order_return = f.order_return(:create, refund_state: 'unconfirmed')
    f.payment(:create, :settled, order: broken.order, espago_charge_id: 'pay_broken')
    f.payment(:create, :settled, order: order_return.order, espago_charge_id: 'pay_1')
    stub_request(:get, "https://sandbox.espago.com/api/charges/pay_broken/refunds/external_id/#{broken.public_id}").to_raise(RuntimeError)
    stub_request(:get, "https://sandbox.espago.com/api/charges/pay_1/refunds/external_id/#{order_return.public_id}")
      .to_return(status: 200, body: { id: 'rfd_1', state: 'executed' }.to_json)

    CheckPaymentsAndRefundsJob.perform_now

    assert_equal 'unconfirmed', broken.reload.refund_state
    assert_equal 'executed', order_return.reload.refund_state
  end

  test 'refuse an unconfirmed refund only when Espago still has none after five minutes' do
    recent = f.order_return(:create, refund_state: 'unconfirmed', created_at: 4.minutes.ago)
    old = f.order_return(:create, refund_state: 'unconfirmed', created_at: 6.minutes.ago)
    f.payment(:create, :settled, order: recent.order, espago_charge_id: 'pay_1')
    f.payment(:create, :settled, order: old.order, espago_charge_id: 'pay_2')
    stub_request(:get, "https://sandbox.espago.com/api/charges/pay_1/refunds/external_id/#{recent.public_id}").to_return(status: 404)
    stub_request(:get, "https://sandbox.espago.com/api/charges/pay_2/refunds/external_id/#{old.public_id}").to_return(status: 404)

    CheckPaymentsAndRefundsJob.perform_now

    assert_equal 'unconfirmed', recent.reload.refund_state
    assert_equal 'refused', old.reload.refund_state
  end

  test 'keep an old refund unconfirmed until Espago says that it has none' do
    order_return = f.order_return(:create, refund_state: 'unconfirmed', created_at: 1.day.ago)
    f.payment(:create, :settled, order: order_return.order, espago_charge_id: 'pay_1')
    lookup = stub_request(:get, "https://sandbox.espago.com/api/charges/pay_1/refunds/external_id/#{order_return.public_id}")
             .to_timeout.then.to_return({ status: 401 }, { status: 500 })

    3.times { CheckPaymentsAndRefundsJob.perform_now }

    assert_requested lookup, times: 3
    assert_equal 'unconfirmed', order_return.reload.refund_state
  end

  test 'do not look up refunds that are finished' do
    order = f.order(:create)
    f.payment(:create, :settled, order:, espago_charge_id: 'pay_1')
    %w[executed rejected failed refused].each { |refund_state| f.order_return(:create, order:, refund_state:) }

    CheckPaymentsAndRefundsJob.perform_now

    assert_equal 0, ::Request.count
  end
end
