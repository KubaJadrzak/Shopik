# typed: true
# frozen_string_literal: true

require "active_support/core_ext/integer/time"
require "bootsnap/setup"
require "bundler/setup"
require "capybara/cuprite"
require "devise/orm/active_record"
require "factory_bot"
require "pagy/extras/countless"
require "rails/all"
require "rails/test_help"
require "sidekiq-scheduler"
require "sidekiq/web"

# monkey patch so that tapioca doesn't override
# the default `new` constructor
class Phlex::SGML
  class << self
    undef_method :new
  end
end
