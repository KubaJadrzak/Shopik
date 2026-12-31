# frozen_string_literal: true
# typed: strict

require 'test_helper'
require 'vcr'

class CardsControllerTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    @user = f.user(:create) #: User
    sign_in @user
  end

  test 'DELETE should delete Espago Client and delete Card' do
    card = f.card(:create, user: @user, espago_client_id: 'cli_a34pqoBJZ1WAhoCB')

    assert_difference -> { Card.count }, -1 do
      VCR.use_cassette('DELETE should delete Espago Client and delete Card') do
        delete card_path(card)
      end
    end

    assert_requested(:delete, 'https://sandbox.espago.com/api/clients/cli_a34pqoBJZ1WAhoCB', times: 1)
    assert_redirected_to account_path
    assert_equal 'We have successfully deleted your Saved Card!', flash[:notice]
  end

  test 'DELETE should delete the card when Espago no longer has its client' do
    card = f.card(:create, user: @user, espago_client_id: 'cli_1')
    stub_request(:delete, 'https://sandbox.espago.com/api/clients/cli_1').to_return(status: 404)

    assert_difference -> { Card.count }, -1 do
      delete card_path(card), as: :turbo_stream
    end

    assert_redirected_to account_path
    assert_equal 'We have successfully deleted your Saved Card!', flash[:notice]
  end

  test 'DELETE should keep the card when Espago does not answer' do
    card = f.card(:create, user: @user, espago_client_id: 'cli_1')
    stub_request(:delete, 'https://sandbox.espago.com/api/clients/cli_1').to_timeout

    assert_no_difference -> { Card.count } do
      delete card_path(card), as: :turbo_stream
    end

    assert_redirected_to account_path
    assert_equal 'We could not delete your Saved Card. Please try again!', flash[:alert]
  end

  test 'DELETE should not delete a card of another user' do
    card = f.card(:create)

    assert_no_difference -> { Card.count } do
      delete card_path(card)
    end

    assert_redirected_to account_path
    assert_equal 'We are experiencing an issue with your Saved Card!', flash[:alert]
    assert_not_requested :delete, "https://sandbox.espago.com/api/clients/#{card.espago_client_id}"
  end

  test 'SHOW should show the card to its owner and ask before deleting it' do
    card = f.card(:create, user: @user)

    get card_path(card)

    assert_response :success
    assert_select 'form[action=?][data-turbo-confirm] button', card_path(card), text: 'Delete', count: 1
  end

  test 'SHOW should say when the card expires and whether it has' do
    get card_path(f.card(:create, user: @user, year: 2030, month: 4))

    assert_select '.col', text: 'Expires: 04/2030', count: 1
    assert_select '.badge', text: 'Valid', count: 1

    get card_path(f.card(:create, user: @user, year: 1.month.ago.year, month: 1.month.ago.month))

    assert_select '.badge', text: 'Expired', count: 1
  end

  test 'SHOW should show N/A for what Espago did not say about the card' do
    get card_path(f.card(:create, user: @user, first_name: nil, last_name: nil))

    assert_select '.col', text: 'First Name: N/A', count: 1
    assert_select '.col', text: 'Last Name: N/A', count: 1
  end

  test 'SHOW should not show a card of another user' do
    get card_path(f.card(:create))

    assert_redirected_to account_path
    assert_equal 'We are experiencing an issue with your Saved Card!', flash[:alert]
  end

  test 'SHOW should redirect to sign in when signed out' do
    card = f.card(:create, user: @user)
    sign_out @user

    get card_path(card)

    assert_redirected_to new_user_session_path
  end
end
