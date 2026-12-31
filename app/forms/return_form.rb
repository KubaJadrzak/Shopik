# typed: strict
# frozen_string_literal: true

class ReturnForm < Shale::Mapper
  include Shale::Builder
  include ActiveModel::Validations
  include Shale::Builder::NestedValidations

  attribute :order_item_ids, Shale::Type::String, collection: true

  validates :order_item_ids, presence: true
end
