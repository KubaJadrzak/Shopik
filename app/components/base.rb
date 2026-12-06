# typed: strict
# frozen_string_literal: true

# Abstract class for all Phlex components that render HTML in this app.
#
# @abstract
class Components::Base < Phlex::Stimulus::Components::Base
  # Include any helpers you want to be available across all components
  include Phlex::Rails::Helpers::Routes
  include Phlex::Rails::Helpers::ButtonTo
  include Phlex::Rails::Helpers::FormFor
  include Phlex::Rails::Helpers::FormWith
  include Phlex::Rails::Helpers::ImageTag
  include Phlex::Rails::Helpers::ImageURL
  include Phlex::Rails::Helpers::NumberToCurrency
  include Phlex::Rails::Helpers::TurboFrameTag
  include Phlex::Rails::Helpers::TurboStreamFrom

  #: -> ApplicationController::HelperProxy
  def h = view_context

  #: -> User?
  def current_user = h.current_user

  if Rails.env.development?
    #: -> void
    def before_template
      newline
      comment { "Before #{self.class.name}" }
      newline
      super
    end

    #: -> void
    def after_template
      newline
      comment { "After #{self.class.name}" }
      newline
      super
    end
  end

end
