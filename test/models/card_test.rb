# frozen_string_literal: true
# typed: strict

require 'test_helper'

class CardTest < ActiveSupport::TestCase
  test 'a card should expire after the last day of its month' do
    card = f.card(:create, year: 2027, month: 3)

    travel_to(Date.new(2027, 3, 31)) { assert_not card.expired? }
    travel_to(Date.new(2027, 4, 1)) { assert_predicate card, :expired? }
  end

  test 'unexpired should keep only the cards that have not expired' do
    travel_to(Date.new(2027, 3, 15)) do
      cards = [[2026, 12], [2027, 2], [2027, 3], [2027, 4], [2028, 1]].map { |year, month| f.card(:create, year:, month:) }

      assert_equal cards.last(3), Card.unexpired.order(:id).to_a
    end
  end
end
