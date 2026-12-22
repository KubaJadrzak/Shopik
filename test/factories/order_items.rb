# frozen_string_literal: true

FactoryBot.define do
  factory :order_item do
    association :order
    association :product
    price { product.price }
  end
end
