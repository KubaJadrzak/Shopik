# frozen_string_literal: true
# typed: strict

ENV['RAILS_ENV'] ||= 'test'
require_relative '../config/environment'
require 'rails/test_help'
require 'webmock/minitest'
require 'soren/webmock'

class Minitest::Test
  # Provides `f`, the typed factory entry point: `f.user(:create)`
  include FactoryBot::Sorbet::TestHelpers
end

VCR.configure do |config|
  config.cassette_library_dir = 'test/cassettes'
  config.hook_into :webmock
end
