# frozen_string_literal: true

FactoryBot.define do
  factory :payment do
    association :order
    amount { 10.00 }
    state { 'new' }
    payment_method { 'secure_web_page' }
    currency { 'PLN' }
    kind { 'sale' }
    created_at { Time.current }
    updated_at { Time.current }

    trait :executed do
      state { 'executed' }
      executed_at { Time.current }
    end

    trait :settled do
      state { 'executed' }
      executed_at { 2.hours.ago }
    end
  end
end
