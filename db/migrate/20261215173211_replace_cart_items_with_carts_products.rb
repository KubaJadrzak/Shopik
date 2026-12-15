# frozen_string_literal: true

class ReplaceCartItemsWithCartsProducts < ActiveRecord::Migration[8.1]
  def up
    drop_table :cart_items

    create_join_table :carts, :products, column_options: { foreign_key: true } do |t|
      t.index %i[cart_id product_id]
      t.index :product_id
    end

    rename_column :order_items, :price_at_purchase, :price
  end

  def down
    raise ActiveRecord::IrreversibleMigration
  end
end
