# typed: strict
# frozen_string_literal: true

class Views::Devise::Passwords::Edit < Views::Devise::Base
  #: -> void
  def view_template
    render Components::DeviseCard.new(title: 'Change Your Password') do
      render Components::FormErrors.new(errors: @resource.errors)
      password_form
      div(class: 'mt-3 text-center') do
        a(class: 'text-muted d-block', href: new_user_registration_path) { 'Sign up' }
        a(class: 'text-muted d-block', href: new_user_session_path) { 'Log in' }
      end
    end
  end

  private

  #: -> void
  def password_form
    form_for @resource, as: :user, url: user_password_path, html: { method: :put }, data: { turbo: 'false' } do |f|
      f.hidden_field :reset_password_token
      div(class: 'form-group') do
        f.label :password, 'New password', class: 'form-label'
        f.password_field :password, autofocus: true, autocomplete: 'new-password', class: 'form-control'
        small(class: 'form-text text-muted') { "#{minimum_password_length} characters minimum" }
      end
      div(class: 'form-group mt-3') do
        f.label :password_confirmation, 'Confirm new password', class: 'form-label'
        f.password_field :password_confirmation, autocomplete: 'new-password', class: 'form-control'
      end
      div(class: 'form-group text-center mt-3') { f.submit 'Change my password', class: 'btn btn-primary' }
    end
  end
end
