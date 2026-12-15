# frozen_string_literal: true

class ReplaceCartsWithCartProducts < ActiveRecord::Migration[8.1]
  def up
    drop_table :carts_products
    drop_table :carts

    create_join_table :users, :products, table_name: :cart_products, column_options: { foreign_key: { on_delete: :cascade } } do |t|
      t.index %i[user_id product_id]
      t.index :product_id
    end
  end

  def down
    raise ActiveRecord::IrreversibleMigration
  end
end
