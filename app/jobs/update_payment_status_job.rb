# typed: strict
# frozen_string_literal: true

class UpdatePaymentStatusJob < ApplicationJob
  queue_as :default

  #: -> void
  def perform
    ::Processor::Charge::CheckPayments.new(::Payment.should_be_checked).process
  end
end
