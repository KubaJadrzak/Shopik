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
    render edit_view
  end

  #: -> void
  def update
    super do |resource|
      next if resource.errors.empty?

      return render edit_view, status: Devise.responder.error_status
    end
  end

  private

  #: -> Views::Devise::Passwords::Edit
  def edit_view
    Views::Devise::Passwords::Edit.new(resource:, minimum_password_length: Devise.password_length.min)
  end
end
