# typed: strict
# frozen_string_literal: true

# Asks for the email address to send password reset instructions to.
class Views::Devise::Passwords::New < Views::Base
  #: (resource: ::User) -> void
  def initialize(resource:)
    @resource = resource
  end

  #: -> void
  def view_template
    render Components::DeviseCard.new(title: 'Forgot Your Password?') do
      form_for @resource, as: :user, url: user_password_path, html: { method: :post }, data: { turbo: 'false' } do |f|
        render Components::DeviseErrorMessages.new(resource: @resource)
        div(class: 'form-group') do
          f.label :email, class: 'form-label'
          f.email_field :email, autofocus: true, autocomplete: 'email', class: 'form-control'
        end
        div(class: 'form-group text-center mt-3') { f.submit 'Send reset instructions', class: 'btn btn-primary' }
      end
      div(class: 'mt-3 text-center') do
        a(class: 'text-muted d-block', href: new_user_registration_path) { 'Sign up' }
        a(class: 'text-muted d-block', href: new_user_session_path) { 'Log in' }
      end
    end
  end
end
