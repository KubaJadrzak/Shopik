# frozen_string_literal: true
# typed: strict

class Product < ApplicationRecord
  validates :title, presence: true
  validates :price, presence: true, numericality: { greater_than: 0 }
end
