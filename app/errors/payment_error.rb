# typed: strict
# frozen_string_literal: true

class PaymentError < ApplicationError
  #: (?String) -> void
  def initialize(message = 'We are experiencing an issue with your payment!') = super
end
