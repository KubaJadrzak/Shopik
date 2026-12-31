# typed: strict
# frozen_string_literal: true

class ReturnForm < ApplicationForm
  attribute :order_item_ids, Shale::Type::String, collection: true

  validates :order_item_ids, presence: true
end
