# typed: strict
# frozen_string_literal: true

class Users::SessionsController < Devise::SessionsController
  #: -> void
  def new
    super do |resource|
      return render Views::Devise::Sessions::New.new(resource:)
    end
  end

  if Rails.env.test? || Rails.env.development?
    skip_before_action :verify_authenticity_token, only: :sign_in_before_test

    #: -> void
    def sign_in_before_test
      user = User.first

      if user
        sign_in(user)
        render json: { message: 'Signed in for test', email: user.email }, status: :ok
      else
        render json: { error: 'No user found' }, status: :not_found
      end
    end
  end
end
