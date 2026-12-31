# frozen_string_literal: true

class IndexCardsByUserAndCardIdentifier < ActiveRecord::Migration[8.1]
  def change
    remove_index :cards, :card_identifier
    add_index :cards, %i[user_id card_identifier], unique: true
  end
end
