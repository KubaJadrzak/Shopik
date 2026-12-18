# typed: strict
# frozen_string_literal: true

class UpdatePaymentStatusJob < ApplicationJob
  queue_as :default

  #: -> void
  def perform
    ::Processor::Charge::CheckUnfinished.new(::Payment.all).process
  end
end
