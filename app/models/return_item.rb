# frozen_string_literal: true
# typed: strict

class ReturnItem < ApplicationRecord
  belongs_to :order_return, class_name: 'Return', foreign_key: :return_id, inverse_of: :return_items
  belongs_to :order_item
end
