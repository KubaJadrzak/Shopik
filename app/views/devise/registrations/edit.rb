# typed: strict
# frozen_string_literal: true

# The form for changing the email address or the password.
class Views::Devise::Registrations::Edit < Views::Base
  #: (resource: ::User, minimum_password_length: Integer?) -> void
  def initialize(resource:, minimum_password_length:)
    @resource = resource
    @minimum_password_length = minimum_password_length
  end

  #: -> void
  def view_template
    render Components::DeviseCard.new(title: 'Edit Account') do
      edit_form
      div(class: 'text-center') { a(class: 'text-muted', href: account_path) { 'Back' } }
    end
  end

  private

  #: -> void
  def edit_form
    form_for @resource, as: :user, url: user_registration_path, html: { method: :put }, data: { turbo: 'false' } do |f|
      div(class: 'form-group') do
        f.label :email, class: 'form-label'
        f.email_field :email, autofocus: true, autocomplete: 'email', class: 'form-control'
      end
      password_fields(f)
      div(class: 'form-group mt-3') do
        f.label :current_password, class: 'form-label'
        whitespace
        small(class: 'form-text text-muted') { '(we need your current password to confirm your changes)' }
        f.password_field :current_password, autocomplete: 'current-password', class: 'form-control'
      end
      div(class: 'form-group text-center mt-4') { f.submit 'Update', class: 'btn btn-primary' }
    end
  end

  # @param f is the form builder
  #: (untyped) -> void
  def password_fields(f)
    div(class: 'form-group mt-3') do
      f.label :password, class: 'form-label'
      whitespace
      small(class: 'form-text text-muted') { "(leave blank if you don't want to change it)" }
      f.password_field :password, autocomplete: 'new-password', class: 'form-control'
      if @minimum_password_length
        small(class: 'form-text text-muted') { "#{@minimum_password_length} characters minimum" }
      end
    end
    div(class: 'form-group mt-3') do
      f.label :password_confirmation, class: 'form-label'
      whitespace
      small(class: 'form-text text-muted') { "(leave blank if you don't want to change it)" }
      f.password_field :password_confirmation, autocomplete: 'new-password', class: 'form-control'
    end
  end
end
