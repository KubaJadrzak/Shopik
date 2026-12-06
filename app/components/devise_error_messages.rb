# typed: strict
# frozen_string_literal: true

# Validation errors of a Devise resource.
class Components::DeviseErrorMessages < Components::Base
  #: (resource: ::User) -> void
  def initialize(resource:)
    @resource = resource
  end

  #: -> void
  def view_template
    errors = @resource.errors
    return if errors.none?

    div(id: 'error_explanation', data: { turbo_cache: 'false' }) do
      h2 do
        I18n.t(
          'errors.messages.not_saved',
          count:    errors.count,
          resource: @resource.class.model_name.human.downcase,
        )
      end
      ul do
        errors.full_messages.each { |message| li { message } }
      end
    end
  end
end
