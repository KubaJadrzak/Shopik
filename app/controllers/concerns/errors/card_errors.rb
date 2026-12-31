# typed: strict
# frozen_string_literal: true

module Errors::CardErrors
  include Kernel
  extend ActiveSupport::Concern

  #: (?String) -> bot
  def card_error!(message = 'We are experiencing an issue with your Saved Card!')
    raise CardError, message
  end
end
