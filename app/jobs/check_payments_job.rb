# typed: strict
# frozen_string_literal: true

class CheckPaymentsJob < ApplicationJob
  queue_as :default

  #: (Array[Integer] payment_ids) -> void
  def perform(payment_ids)
    ::Processor::Charge::CheckPayments.new(::Payment.should_be_checked.where(id: payment_ids)).process
  end
end
