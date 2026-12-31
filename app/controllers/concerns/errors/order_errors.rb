# typed: strict
# frozen_string_literal: true

module Errors::OrderErrors
  include Kernel
  extend ActiveSupport::Concern

  #: (?String) -> bot
  def order_error!(message = 'We are experiencing an issue with your Order!')
    raise OrderError, message
  end
end
