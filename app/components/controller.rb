# typed: strict
# frozen_string_literal: true

# Abstract class for all Phlex components
# that wrap Stimulus.js controllers in this app.
#
# @abstract
class Components::Controller < Phlex::Stimulus::Components::Controller
  class << self
    # Returns the name of the data attribute (without the initial `"data-"`)
    # that sets a Stimulus value of this controller
    # eg.
    #
    #     PaymentController.value_key(:public_key) #=> "payment-public-key-value"
    #
    #: (Symbol) -> String
    def value_key(name)
      "#{controller_name}-#{name.to_s.dasherize}-value"
    end
  end
end
