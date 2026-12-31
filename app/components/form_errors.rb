# typed: strict
# frozen_string_literal: true

class Components::FormErrors < Components::Base
  #: (errors: ActiveModel::Errors) -> void
  def initialize(errors:)
    @errors = errors
  end

  #: -> void
  def view_template
    return if @errors.none?

    div(class: 'alert alert-danger') do
      h5 { 'Please correct the following:' }
      ul do
        @errors.full_messages.each { |message| li { message } }
      end
    end
  end
end
