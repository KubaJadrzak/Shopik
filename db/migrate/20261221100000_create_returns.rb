# frozen_string_literal: true

class CreateReturns < ActiveRecord::Migration[8.1]
  def change
    create_table :returns do |t|
      t.references :order, null: false, foreign_key: true
      t.string :public_id, null: false, index: { unique: true }
      t.decimal :amount, precision: 10, scale: 2, null: false
      t.string :state, null: false, default: 'new'
      t.string :espago_refund_id
      t.timestamps
    end

    create_table :return_items do |t|
      t.references :return, null: false, foreign_key: true
      t.references :order_item, null: false, foreign_key: true
    end
    add_index :return_items, %i[return_id order_item_id], unique: true
  end
end
