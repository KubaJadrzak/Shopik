# frozen_string_literal: true

FactoryBot.define do
  factory :card do
    association :user
    last4 { '0006' }
    first_name { 'John ' }
    last_name { 'Doe' }
    espago_client_id { 'cli_9d05-phkJnJOajc0' }
    card_identifier { 'cid_9cfzW0qxuoyOOi5h' }
    year { Date.current.year + 2 }
    month { 1 }
    company { 'VI' }
  end
end
