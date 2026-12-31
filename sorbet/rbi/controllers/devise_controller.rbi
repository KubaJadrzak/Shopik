# typed: strict

# Devise takes its parent class from `config.parent_controller`, which the shared annotations leave out.
class DeviseController < ApplicationController
  sig { returns(::User) }
  def resource; end
end
