# frozen_string_literal: true

FactoryBot.define do
  factory :response do
    association :payment
    raw_body { { id: 'pay_1', state: 'executed' }.to_json }
  end
end
