# typed: strict
# frozen_string_literal: true

class CheckPaymentsAndRefundsJob < ApplicationJob
  queue_as :default

  #: -> void
  def perform
    ::Processor::Charge::CheckPayments.new(::Payment.should_be_checked).process
    ::Return.refund_unfinished.find_each { |order_return| Rails.error.handle { ::Processor::Refund::Check.new(order_return).process } }
  end
end
