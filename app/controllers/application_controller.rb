# typed: strict
# frozen_string_literal: true

class ApplicationController < ActionController::Base
  allow_browser versions: :modern
  # Every page is a Phlex view that renders Components::Layout itself.
  layout false
  rescue_from ApplicationError, with: :redirect_to_account

  private

  #: (ApplicationError) -> void
  def redirect_to_account(error)
    redirect_to account_path, alert: error.message
  end
end
