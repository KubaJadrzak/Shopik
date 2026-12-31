# typed: strict
# frozen_string_literal: true

module Shopik
  class << self
    # Built on first use rather than at boot, so that tasks that boot without credentials still run.
    #: -> EspagoClient::Env
    def espago_env
      @espago_env ||= EspagoClient::Env.new(
        base_url: ENV.fetch('ESPAGO_BASE_URL'),
        app_id:   Rails.application.credentials.dig(:espago, :app_id),
        password: Rails.application.credentials.dig(:espago, :password),
      ) #: EspagoClient::Env?
    end
  end
end
