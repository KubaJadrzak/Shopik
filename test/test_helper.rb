# frozen_string_literal: true
# typed: strict

require 'simplecov'
SimpleCov.start('rails') do |config|
  config.enable_coverage(:branch)
  config.group('Components', 'app/components')
  config.group('Services', 'app/services')
end

ENV['RAILS_ENV'] ||= 'test'
require_relative '../config/environment'
require 'rails/test_help'
require 'webmock/minitest'

class Minitest::Test
  # Provides `f`, the typed factory entry point: `f.user(:create)`
  include FactoryBot::Sorbet::TestHelpers
end

VCR.configure do |config|
  config.cassette_library_dir = 'test/cassettes'
  config.hook_into :webmock
  config.filter_sensitive_data('<ESPAGO_APP_ID>') { Rails.application.credentials.dig(:espago, :app_id) }
  config.before_record do |interaction|
    interaction.request.headers.delete('Authorization')
  end
end
