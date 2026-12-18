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
    assert_equal 'Paid', order.state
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

  test 'do not check payments that are finished' do
    %w[executed reversed refunded rejected refused].each { |state| f.payment(:create, state:, espago_charge_id: 'pay_1') }

    UpdatePaymentStatusJob.perform_now

    assert_equal 0, ::Request.count
  end

  private

  #: (::Payment) -> WebMock::RequestStub
  def stub_lookup(payment)
    stub_request(:get, "https://sandbox.espago.com/api/charges/external_id/#{payment.public_id}")
  end
end
