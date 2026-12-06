# typed: strict
# frozen_string_literal: true

# The sign up form.
class Views::Devise::Registrations::New < Views::Base
  #: (resource: ::User) -> void
  def initialize(resource:)
    @resource = resource
  end

  #: -> void
  def view_template
    render Components::DeviseCard.new(title: 'Sign Up') do
      errors
      sign_up_form
      div(class: 'mt-3 text-center') do
        a(class: 'text-muted', href: new_user_session_path) { 'Already have an account? Sign In' }
      end
    end
  end

  private

  #: -> void
  def errors
    return if @resource.errors.none?

    div(class: 'alert alert-danger') do
      h5 { 'There were problems with your sign up:' }
      ul do
        @resource.errors.full_messages.each { |message| li { message } }
      end
    end
  end

  #: -> void
  def sign_up_form
    form_for @resource, as: :user, url: user_registration_path, data: { turbo: 'false' } do |f|
      div(class: 'form-group') do
        f.label :username, class: 'form-label'
        f.text_field :username, autofocus: true, class: 'form-control'
      end
      div(class: 'form-group') do
        f.label :email, class: 'form-label'
        f.email_field :email, autofocus: true, class: 'form-control'
      end
      div(class: 'form-group') do
        f.label :password, class: 'form-label'
        f.password_field :password, class: 'form-control'
      end
      div(class: 'form-group') do
        f.label :password_confirmation, class: 'form-label'
        f.password_field :password_confirmation, class: 'form-control'
      end
      div(class: 'form-group text-center mt-3') { f.submit 'Sign Up', class: 'btn btn-primary' }
    end
  end
end
