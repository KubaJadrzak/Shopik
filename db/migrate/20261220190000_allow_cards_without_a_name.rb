# frozen_string_literal: true

class AllowCardsWithoutAName < ActiveRecord::Migration[8.1]
  def change
    change_column_null :cards, :first_name, true
    change_column_null :cards, :last_name, true
  end
end
