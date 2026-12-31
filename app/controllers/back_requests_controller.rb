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

  private

  #: -> void
  def authenticate_espago!
    espago = Rails.application.credentials.espago!

    http_basic_authenticate_or_request_with(name: espago.login_basic_auth!, password: espago.password_basic_auth!)
  end
end
