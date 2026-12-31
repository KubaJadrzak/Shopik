# typed: strict
# frozen_string_literal: true

# @abstract
class Views::Devise::Base < Views::Base
  #: (resource: ::User) -> void
  def initialize(resource:)
    @resource = resource
  end
end
