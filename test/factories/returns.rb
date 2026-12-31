# frozen_string_literal: true

FactoryBot.define do
  factory :order_return, class: 'Return' do
    association :order
    order_items { order.order_items }
    amount { order_items.sum(&:price) }
    refund_state { 'executed' }
  end
end
