# typed: strict
# frozen_string_literal: true

class ResignPaymentJob < ApplicationJob
  queue_as :default

  #: -> void
  def perform
    handle_resigned_payments
  end

  private

  #: -> void
  def handle_resigned_payments
    ::Payment.should_be_resigned.find_each do |payment|
      payment.state = 'resigned'
      order = payment.order #: as !nil
      order.state = 'Payment Resigned'

      order.save(validate: false) && payment.save(validate: false)
    end
  end
end
