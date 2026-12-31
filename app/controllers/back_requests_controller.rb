# frozen_string_literal: true
# typed: strict

class BackRequestsController < ApplicationController
  skip_before_action :verify_authenticity_token, only: [:receive]
  before_action :authenticate_espago!

  #: -> void
  def receive
    back_request = EspagoClient::BackRequest.new(request.raw_post)

    check = ::Processor::BackRequest::Receive.new(back_request).process

    head check&.request_uncertain? ? :service_unavailable : :ok
  rescue EspagoClient::ParseError
    head :bad_request
  end

  #: -> bool
  def authenticate_espago!
    login = Rails.application.credentials.dig(:espago, :login_basic_auth).to_s
    expected_password = Rails.application.credentials.dig(:espago, :password_basic_auth).to_s

    authenticate_or_request_with_http_basic do |username, password|
      login.present? && expected_password.present? &&
        ActiveSupport::SecurityUtils.secure_compare(username, login) &
          ActiveSupport::SecurityUtils.secure_compare(password, expected_password)
    end
  end
end
