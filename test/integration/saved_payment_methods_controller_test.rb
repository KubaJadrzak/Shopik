# frozen_string_literal: true
# typed: strict

require 'test_helper'
require 'vcr'

class SavedPaymentMethodsControllerTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    sign_in user
  end


  test 'DELETE should delete Espago Client and delete Saved Payment Method' do
    saved_payment_method = f.saved_payment_method(:create, user: user, espago_client_id: 'cli_9d050JomHmRWQFi2')
    user.save

    assert_difference -> { SavedPaymentMethod.count }, -1 do
      VCR.use_cassette('DELETE should delete Espago Client and delete Saved Payment Method') do
        delete saved_payment_method_path(saved_payment_method)
      end
    end

    assert_requested(:delete, 'https://sandbox.espago.com/api/clients/cli_9d050JomHmRWQFi2', times: 1)
  end

  private

  #: -> User
  def user
    @user ||= f.user(:create) #: User?
  end

end
