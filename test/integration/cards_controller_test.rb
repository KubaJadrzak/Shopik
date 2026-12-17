# frozen_string_literal: true
# typed: strict

require 'test_helper'
require 'vcr'

class CardsControllerTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    sign_in user
  end

  test 'DELETE should delete Espago Client and delete Card' do
    card = f.card(:create, user: user, espago_client_id: 'cli_a34pqoBJZ1WAhoCB')
    user.save

    assert_difference -> { Card.count }, -1 do
      VCR.use_cassette('DELETE should delete Espago Client and delete Card') do
        delete card_path(card)
      end
    end

    assert_requested(:delete, 'https://sandbox.espago.com/api/clients/cli_a34pqoBJZ1WAhoCB', times: 1)
  end

  private

  #: -> User
  def user
    @user ||= f.user(:create) #: User?
  end
end
