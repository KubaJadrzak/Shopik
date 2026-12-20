# frozen_string_literal: true
# typed: strict

require 'test_helper'

class UpdatePaymentStatusJobTest < ActiveJob::TestCase
  test 'update payment status of payment with awaiting state' do
    payment = f.payment(:create, state: 'new', espago_charge_id: 'pay_9d0vezjGTyA9iUYd')
    order = payment.order #: as !nil

    VCR.use_cassette('update payment status of payment with awaiting state') do
      UpdatePaymentStatusJob.perform_now
    end

    payment.reload
    order.reload

    assert_equal 'executed', payment.state
    assert_equal 'Shipped', order.state
  end

  test 'keep checking the other payments when the check of one raises' do
    broken = f.payment(:create, state: 'new', espago_charge_id: 'pay_broken', created_at: 1.minute.ago)
    payment = f.payment(:create, state: 'new', espago_charge_id: 'pay_1')
    stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_broken').to_raise(RuntimeError)
    stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_1')
      .to_return(status: 200, body: { id: 'pay_1', state: 'executed' }.to_json)

    UpdatePaymentStatusJob.perform_now

    assert_equal 'new', broken.reload.state
    assert_equal 'executed', payment.reload.state
  end

  test 'look up an unconfirmed payment by its external_id' do
    payment = f.payment(:create, state: 'unconfirmed', payment_method: 'iframe')
    stub_lookup(payment).to_return(status: 200, body: { id: 'pay_1', state: 'rejected' }.to_json)

    UpdatePaymentStatusJob.perform_now

    assert_equal 'rejected', payment.reload.state
    assert_equal 'pay_1', payment.espago_charge_id
  end

  test 'refuse an unconfirmed payment only when Espago still has no charge after five minutes' do
    recent = f.payment(:create, state: 'unconfirmed', payment_method: 'iframe', created_at: 4.minutes.ago)
    old = f.payment(:create, state: 'unconfirmed', payment_method: 'iframe', created_at: 6.minutes.ago)
    [recent, old].each { |payment| stub_lookup(payment).to_return(status: 404) }

    UpdatePaymentStatusJob.perform_now

    assert_equal 'unconfirmed', recent.reload.state
    assert_equal 'refused', old.reload.state
  end

  test 'keep an old payment unconfirmed while Espago does not answer' do
    payment = f.payment(:create, state: 'unconfirmed', payment_method: 'iframe', created_at: 1.day.ago)
    stub_lookup(payment).to_timeout

    UpdatePaymentStatusJob.perform_now

    assert_equal 'unconfirmed', payment.reload.state
  end

  test 'refuse an old payment whose customer never got the address of the page' do
    recent = f.payment(:create, state: 'new', created_at: 4.minutes.ago)
    old = f.payment(:create, state: 'new', created_at: 6.minutes.ago)

    UpdatePaymentStatusJob.perform_now

    assert_equal 'new', recent.reload.state
    assert_equal 'refused', old.reload.state
  end

  test 'check a paid payment until Espago settles its charge' do
    payment = f.payment(:create, :executed, espago_charge_id: 'pay_1')

    stub_check('pay_1', reversable: true)
    UpdatePaymentStatusJob.perform_now
    assert_not_predicate payment.reload, :settled?

    travel 5.minutes
    check = stub_check('pay_1')
    2.times do
      UpdatePaymentStatusJob.perform_now
      travel 5.minutes
    end
    assert_predicate payment.reload, :settled?
    assert_requested check, times: 2
  end

  test 'do not check payments that are finished' do
    f.payment(:create, :settled, espago_charge_id: 'pay_1')
    %w[reversed refunded rejected refused].each { |state| f.payment(:create, state:, espago_charge_id: 'pay_1') }

    UpdatePaymentStatusJob.perform_now

    assert_equal 0, ::Request.count
  end

  test 'look up an unconfirmed return by its external_id' do
    order_return = unconfirmed_return
    stub_refund_lookup(order_return).to_return(status: 200, body: { id: 'rfd_1', state: 'executed' }.to_json)

    UpdatePaymentStatusJob.perform_now

    order_return.reload
    assert_equal 'executed', order_return.state
    assert_equal 'rfd_1', order_return.espago_refund_id
    assert_equal %w[find_refund], order_return.payment&.requests&.map(&:action)
  end

  test 'refuse an unconfirmed return only when Espago still has no refund after five minutes' do
    recent = unconfirmed_return(created_at: 4.minutes.ago)
    old = unconfirmed_return(created_at: 6.minutes.ago)
    [recent, old].each { |order_return| stub_refund_lookup(order_return).to_return(status: 404) }

    UpdatePaymentStatusJob.perform_now

    assert_equal 'unconfirmed', recent.reload.state
    assert_equal 'refused', old.reload.state
  end

  test 'keep an old return unconfirmed while Espago does not answer' do
    order_return = unconfirmed_return(created_at: 1.day.ago)
    stub_refund_lookup(order_return).to_timeout

    UpdatePaymentStatusJob.perform_now

    assert_equal 'unconfirmed', order_return.reload.state
  end

  test 'do not look up returns that are finished' do
    %w[executed rejected refused].each { |state| unconfirmed_return.update!(state:) }

    UpdatePaymentStatusJob.perform_now

    assert_equal 0, ::Request.count
  end

  private

  #: (?created_at: ActiveSupport::TimeWithZone) -> ::Return
  def unconfirmed_return(created_at: Time.current)
    order = f.payment(:create, :settled, espago_charge_id: 'pay_1').order #: as !nil
    order.returns.create!(amount: 10.00, state: 'unconfirmed', order_items: order.order_items, created_at:)
  end

  #: (::Return) -> WebMock::RequestStub
  def stub_refund_lookup(order_return)
    stub_request(:get, "https://sandbox.espago.com/api/charges/pay_1/refunds/external_id/#{order_return.public_id}")
  end

  #: (String espago_charge_id, ?reversable: bool?) -> WebMock::RequestStub
  def stub_check(espago_charge_id, reversable: nil)
    stub_request(:get, "https://sandbox.espago.com/api/charges/#{espago_charge_id}")
      .to_return(status: 200, body: { id: espago_charge_id, state: 'executed', reversable: }.compact.to_json)
  end

  #: (::Payment) -> WebMock::RequestStub
  def stub_lookup(payment)
    stub_request(:get, "https://sandbox.espago.com/api/charges/external_id/#{payment.public_id}")
  end
end
