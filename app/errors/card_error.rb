# typed: strict
# frozen_string_literal: true

class CardError < ApplicationError
  #: (?String) -> void
  def initialize(message = 'We are experiencing an issue with your Saved Card!') = super
end
