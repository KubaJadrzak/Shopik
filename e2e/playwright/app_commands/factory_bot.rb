# frozen_string_literal: true

command_options.map do |factory_method, *arguments|
  CypressOnRails::SmartFactoryWrapper.public_send(factory_method, *arguments)
end
