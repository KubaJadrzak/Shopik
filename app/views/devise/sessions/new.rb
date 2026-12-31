# typed: strict
# frozen_string_literal: true

class Views::Devise::Sessions::New < Views::Devise::Base
  #: -> void
  def view_template
    render Components::DeviseCard.new(title: 'Sign In', column: 'col-lg-6') do
      sign_in_form
      div(class: 'mt-3 text-center') do
        a(class: 'text-muted', href: new_user_password_path) { 'Forgot your password?' }
      end
      div(class: 'mt-3 text-center') do
        a(class: 'text-muted', href: new_user_registration_path) { "Don't have an account? Create one" }
      end
    end
    div(class: 'mt-3 text-center') do
      button_to 'Sign in as Example User', user_session_path,
                params: { user: { email: 'user1@example.com', password: 'password' } }, class: 'btn btn-primary'
    end
  end

  private

  #: -> void
  def sign_in_form
    form_for @resource, as: :user, url: user_session_path do |f|
      div(class: 'form-group') do
        f.label :email, class: 'form-label'
        f.email_field :email, autofocus: true, class: 'form-control'
      end
      div(class: 'form-group') do
        f.label :password, class: 'form-label'
        f.password_field :password, class: 'form-control'
      end
      div(class: 'form-group') do
        f.check_box :remember_me
        whitespace
        f.label :remember_me, class: 'form-label'
      end
      div(class: 'form-group text-center') { f.submit 'Sign In', class: 'btn btn-primary' }
    end
  end
end
