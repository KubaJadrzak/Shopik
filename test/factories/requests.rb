# frozen_string_literal: true

FactoryBot.define do
  factory :request do
    association :payment
    action { :check_charge }
    http_method { 'get' }
    path { 'api/charges/pay_1' }
  end
end
