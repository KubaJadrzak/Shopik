# typed: strict
# frozen_string_literal: true

class Users::PasswordsController < Devise::PasswordsController
  #: -> void
  def new
    super
    render Views::Devise::Passwords::New.new(resource:)
  end

  #: -> void
  def create
    super do |resource|
      next if resource.errors.empty?

      return render Views::Devise::Passwords::New.new(resource:), status: Devise.responder.error_status
    end
  end

  #: -> void
  def edit
    super
    render Views::Devise::Passwords::Edit.new(resource:)
  end

  #: -> void
  def update
    super do |resource|
      next if resource.errors.empty?

      return render Views::Devise::Passwords::Edit.new(resource:), status: Devise.responder.error_status
    end
  end
end
