# frozen_string_literal: true

class RemoveStateFromCards < ActiveRecord::Migration[8.1]
  def change
    remove_column :cards, :state, :string, default: 'unverified', null: false
  end
end
