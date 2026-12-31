# typed: strict
# frozen_string_literal: true

class Users::SessionsController < Devise::SessionsController
  #: -> void
  def new
    super do |resource|
      return render Views::Devise::Sessions::New.new(resource:)
    end
  end
end
