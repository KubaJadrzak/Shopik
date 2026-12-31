# typed: strict
class AuthenticatedController < ApplicationController
  sig { returns(::User) }
  def current_user; end
end
