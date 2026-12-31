# frozen_string_literal: true

FactoryBot.define do
  factory :payment do
    association :order
    amount { 10.00 }
    state { 'new' }
    integration { 'secure_web_page' }
    currency { 'PLN' }

    trait :executed do
      state { 'executed' }
    end

    trait :settled do
      state { 'executed' }
      settled_at { 2.days.ago }
    end
  end
end
