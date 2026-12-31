# typed: strict
# frozen_string_literal: true

# @abstract
class Views::Users::Base < Views::Base
  #: -> void
  def view_template
    turbo_stream_from current_user
    div(class: 'row') do
      div(class: 'col-lg-3 mb-4') { sidebar }
      div(class: 'col-lg-9') { content }
    end
  end

  private

  # @abstract
  #: -> void
  def content = super

  #: -> void
  def sidebar
    div(class: 'list-group') do
      a(class: 'list-group-item list-group-item-action', href: account_path) { 'Orders' }
      a(class: 'list-group-item list-group-item-action', href: account_cards_path) { 'Saved Cards' }
      button_to 'Edit Account', edit_user_registration_path,
                method: :get, class: 'list-group-item list-group-item-action'
      button_to 'Logout', destroy_user_session_path,
                method: :delete, class: 'list-group-item list-group-item-action text-danger'
      button_to 'Delete Account', user_registration_path,
                method: :delete, class: 'list-group-item list-group-item-action text-danger',
                form: { data: { turbo_confirm: "Delete your account? This can't be undone." } }
    end
  end
end
