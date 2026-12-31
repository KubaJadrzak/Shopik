# typed: strict
class ApplicationController < ActionController::Base
  sig { returns(T.nilable(::User)) }
  def current_user; end

  # The view context, where Phlex components (`Components::Base#h`) reach Devise's helpers
  class HelperProxy
    sig { returns(T.nilable(::User)) }
    def current_user; end
  end
end
