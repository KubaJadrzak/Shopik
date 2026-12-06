# frozen_string_literal: true

# Devise's password reset, rendering Phlex views where Devise renders templates.
class Users::PasswordsController < Devise::PasswordsController
  def new
    super
    render Views::Devise::Passwords::New.new(resource:)
  end

  def create
    super do |resource|
      next if resource.errors.empty?

      return render Views::Devise::Passwords::New.new(resource:), status: Devise.responder.error_status
    end
  end

  def edit
    super
    render edit_view
  end

  def update
    super do |resource|
      next if resource.errors.empty?

      set_minimum_password_length
      return render edit_view, status: Devise.responder.error_status
    end
  end

  private

  def edit_view
    Views::Devise::Passwords::Edit.new(resource:, minimum_password_length: @minimum_password_length)
  end
end
