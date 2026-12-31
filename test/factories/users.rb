# frozen_string_literal: true

FactoryBot.define do
  factory :user do
    sequence(:email) { |n| "jan.kowalski#{n}@example.com" }
    password { 'example123' }
    password_confirmation { 'example123' }

    trait :with_failed_order do
      after(:create) do |user|
        create(:payment, order: create(:order, user: user), state: 'rejected')
      end
    end

    trait :with_card do
      after(:create) do |user|
        create(:card, user: user)
      end
    end
  end
end
