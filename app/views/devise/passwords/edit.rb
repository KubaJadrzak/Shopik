# typed: strict
# frozen_string_literal: true

# Sets a new password using the token from the reset instructions email.
class Views::Devise::Passwords::Edit < Views::Base
  #: (resource: ::User, minimum_password_length: Integer?) -> void
  def initialize(resource:, minimum_password_length:)
    @resource = resource
    @minimum_password_length = minimum_password_length
  end

  #: -> void
  def view_template
    h2 { 'Change your password' }
    form_for @resource, as: :user, url: user_password_path, html: { method: :put } do |f|
      render Components::DeviseErrorMessages.new(resource: @resource)
      f.hidden_field :reset_password_token
      div(class: 'field') do
        f.label :password, 'New password'
        br
        if @minimum_password_length
          em { "(#{@minimum_password_length} characters minimum)" }
          br
        end
        f.password_field :password, autofocus: true, autocomplete: 'new-password'
      end
      div(class: 'field') do
        f.label :password_confirmation, 'Confirm new password'
        br
        f.password_field :password_confirmation, autocomplete: 'new-password'
      end
      div(class: 'actions') { f.submit 'Change my password' }
    end
    a(href: new_user_session_path) { 'Log in' }
    br
    a(href: new_user_registration_path) { 'Sign up' }
    br
  end
end
