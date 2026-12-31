# typed: strict
# frozen_string_literal: true

class PaymentForm < ApplicationForm
  attribute :order_number, Shale::Type::String
  attribute :payment_method, Shale::Type::String
  attribute :card_token, Shale::Type::String
  attribute :save_card, Shale::Type::Boolean

  validates :order_number, :payment_method, presence: true
end
