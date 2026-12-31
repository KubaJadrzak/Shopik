# typed: strict
# frozen_string_literal: true

class OrderError < ApplicationError
  #: (?String) -> void
  def initialize(message = 'We are experiencing an issue with your Order!') = super
end
