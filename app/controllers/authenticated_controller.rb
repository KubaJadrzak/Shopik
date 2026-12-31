# typed: strict
# frozen_string_literal: true

# @abstract
class AuthenticatedController < ApplicationController
  before_action :authenticate_user!
end
