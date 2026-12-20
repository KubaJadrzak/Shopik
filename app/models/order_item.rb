# frozen_string_literal: true
# typed: strict

class OrderItem < ApplicationRecord
  belongs_to :order
  belongs_to :product

  validates :price, presence: true

  delegate :title, to: :product
end
