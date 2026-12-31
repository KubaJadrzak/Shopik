# frozen_string_literal: true

require 'cypress_on_rails/smart_factory_wrapper'

CypressOnRails::SmartFactoryWrapper.configure(
  always_reload: false,
  factory:       FactoryBot,
  files:         [Rails.root.join('test', 'factories', '**', '*.rb')],
)
