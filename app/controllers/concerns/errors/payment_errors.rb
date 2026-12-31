# typed: strict
# frozen_string_literal: true

# @requires_ancestor: Kernel
module Errors::PaymentErrors
  extend ActiveSupport::Concern

  #: (?String) -> bot
  def payment_error!(message = 'We are experiencing an issue with your payment!')
    raise PaymentError, message
  end
end
