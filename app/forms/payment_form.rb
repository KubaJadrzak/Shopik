# typed: strict
# frozen_string_literal: true

class PaymentForm < ApplicationForm
  attribute :order_number, Shale::Type::String
  attribute :integration, Shale::Type::String
  attribute :card_token, Shale::Type::String
  attribute :save_card, Shale::Type::Boolean

  validates :order_number, :integration, presence: true
end
