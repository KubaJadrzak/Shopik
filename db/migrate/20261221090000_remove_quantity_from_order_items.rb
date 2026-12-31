# frozen_string_literal: true

class RemoveQuantityFromOrderItems < ActiveRecord::Migration[8.1]
  def change
    remove_column :order_items, :quantity, :integer, default: 1, null: false
  end
end
