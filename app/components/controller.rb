# typed: strict
# frozen_string_literal: true

# @abstract
class Components::Controller < Phlex::Stimulus::Components::Controller
  class << self
    #: (Symbol) -> String
    def value_key(name)
      "#{controller_name}-#{name.to_s.dasherize}-value"
    end
  end
end
