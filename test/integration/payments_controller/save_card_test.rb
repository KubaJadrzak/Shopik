# typed: strict
# frozen_string_literal: true

require 'test_helper'

module PaymentsControllerTest
  class SaveCardTest < ActionDispatch::IntegrationTest
    include Devise::Test::IntegrationHelpers
    include ActiveJob::TestHelper

    setup do
      @user = f.user(:create) #: User
      @order = f.order(:create, user: @user) #: Order
      sign_in @user
    end

    test 'FINISH should save the card of a storing payment once' do
      payment = f.payment(:create, order: @order, espago_charge_id: 'pay_1', cof: :storing)
      card = { card_identifier: 'cid_1', last4: '0006', company: 'VI', first_name: 'Jan', last_name: 'Kowalski', month: 1, year: 2030 }
      stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_1')
        .to_return(status: 200, body: { id: 'pay_1', state: 'executed', client: 'cli_new', card: }.to_json)

      2.times { get finish_payment_path(payment) }

      saved = @user.cards.sole
      assert_equal 'cli_new', saved.espago_client_id
      assert_equal 'cid_1', saved.card_identifier
      assert_equal ['VI', '0006', 'Jan', 'Kowalski', 1, 2030], [saved.company, saved.last4, saved.first_name, saved.last_name, saved.month, saved.year]
      assert_equal saved, payment.reload.card
    end

    test 'FINISH should save the card once when two checks of the payment overlap' do
      payment = f.payment(:create, order: @order, espago_charge_id: 'pay_1', cof: :storing)
      charge = { id: 'pay_1', state: 'executed', client: 'cli_new', card: { last4: '0006', month: 1, year: 2030 } }.to_json
      check = stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_1')
      check.to_return do
        check.to_return(status: 200, body: charge)
        Processor::Charge::Check.new(Payment.find(payment.id)).process
        { status: 200, body: charge }
      end

      get finish_payment_path(payment)

      assert_requested check, times: 2
      assert_equal @user.cards.sole, payment.reload.card
    end

    test 'FINISH should not bring back a Saved Card that the customer deleted after paying' do
      payment = f.payment(:create, :executed, order: @order, espago_charge_id: 'pay_1', cof: :storing)
      charge = { id: 'pay_1', state: 'executed', client: 'cli_deleted', card: { last4: '0006', month: 1, year: 2030 } }
      stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_1').to_return(status: 200, body: charge.to_json)

      get finish_payment_path(payment)

      assert_equal 0, Card.count
      assert_predicate payment.reload, :settled?
    end

    test 'FINISH should move a Saved Card to the new client when the same card is saved again' do
      saved = f.card(:create, user: @user, espago_client_id: 'cli_old', card_identifier: 'cid_1')
      payment = f.payment(:create, order: @order, espago_charge_id: 'pay_1', cof: :storing)
      card = { card_identifier: 'cid_1', last4: '0006', company: 'VI', first_name: 'Jan', last_name: 'Kowalski', month: 2, year: 2031 }
      stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_1')
        .to_return(status: 200, body: { id: 'pay_1', state: 'executed', client: 'cli_new', card: }.to_json)

      assert_enqueued_with(job: DeleteEspagoClientJob, args: ['cli_old']) { get finish_payment_path(payment) }

      assert_equal saved, @user.cards.sole
      assert_equal 'cli_new', saved.reload.espago_client_id
      assert_equal [2, 2031], [saved.month, saved.year]
      assert_equal saved, payment.reload.card
    end

    test 'FINISH should not replace another Saved Card when neither card has an identifier' do
      f.card(:create, user: @user, espago_client_id: 'cli_old', card_identifier: nil)
      payment = f.payment(:create, order: @order, espago_charge_id: 'pay_1', cof: :storing)
      charge = { id: 'pay_1', state: 'executed', client: 'cli_new', card: { last4: '0006', month: 1, year: 2030 } }
      stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_1').to_return(status: 200, body: charge.to_json)

      get finish_payment_path(payment)

      assert_equal %w[cli_new cli_old], @user.cards.pluck(:espago_client_id).sort
    end

    test 'FINISH should not move a Saved Card of another user that has the same card' do
      others = f.card(:create, espago_client_id: 'cli_other', card_identifier: 'cid_1')
      payment = f.payment(:create, order: @order, espago_charge_id: 'pay_1', cof: :storing)
      card = { card_identifier: 'cid_1', last4: '0006', company: 'VI', month: 1, year: 2030 }
      stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_1')
        .to_return(status: 200, body: { id: 'pay_1', state: 'executed', client: 'cli_new', card: }.to_json)

      get finish_payment_path(payment)

      assert_equal 'cli_new', @user.cards.sole.espago_client_id
      assert_equal 'cli_other', others.reload.espago_client_id
      assert_no_enqueued_jobs only: DeleteEspagoClientJob
    end

    test 'FINISH should not save a card that the customer did not choose to save' do
      payment = f.payment(:create, order: @order, espago_charge_id: 'pay_1')
      card = { card_identifier: 'cid_1', last4: '0006', company: 'VI', month: 1, year: 2030 }
      stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_1')
        .to_return(status: 200, body: { id: 'pay_1', state: 'executed', client: 'cli_1', card: }.to_json)

      get finish_payment_path(payment)

      assert_equal 'executed', payment.reload.state
      assert_equal 0, Card.count
    end

    test 'FINISH should not save the card of a rejected payment' do
      payment = f.payment(:create, order: @order, espago_charge_id: 'pay_1', cof: :storing)
      card = { card_identifier: 'cid_1', last4: '0006', company: 'VI', month: 1, year: 2030 }
      stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_1')
        .to_return(status: 200, body: { id: 'pay_1', state: 'rejected', client: 'cli_1', card: }.to_json)

      get finish_payment_path(payment)

      assert_equal 'Payment rejected!', flash[:alert]
      assert_equal 'rejected', payment.reload.state
      assert_equal 0, Card.count
    end

    test 'FINISH should record a paid payment and save a card that carries no name' do
      payment = f.payment(:create, order: @order, espago_charge_id: 'pay_1', cof: :storing)
      card = { last4: '0006', company: 'VI', first_name: nil, last_name: nil, month: 1, year: 2030 }
      stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_1')
        .to_return(status: 200, body: { id: 'pay_1', state: 'executed', client: 'cli_new', card: }.to_json)

      get finish_payment_path(payment)

      assert_equal 'Payment successful!', flash[:notice]
      assert_equal 'executed', payment.reload.state
      assert_nil payment.card&.first_name
      assert_equal 'cli_new', payment.card&.espago_client_id
    end

    test 'FINISH should record a paid payment even when its card cannot be saved, and delete the new client' do
      payment = f.payment(:create, order: @order, espago_charge_id: 'pay_1', cof: :storing)
      stub_request(:get, 'https://sandbox.espago.com/api/charges/pay_1')
        .to_return(status: 200, body: { id: 'pay_1', state: 'executed', client: 'cli_new', card: { last4: '0006' } }.to_json)

      assert_enqueued_with(job: DeleteEspagoClientJob, args: ['cli_new']) { get finish_payment_path(payment) }

      assert_equal 0, Card.count
      assert_equal "Payment successful, but we couldn't save your card.", flash[:notice]
      assert_equal 'executed', payment.reload.state
    end
  end
end
