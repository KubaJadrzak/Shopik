# frozen_string_literal: true

class ReplacePayableWithOrderOnPayments < ActiveRecord::Migration[8.1]
  def up
    add_reference :payments, :order, foreign_key: true

    execute "UPDATE payments SET order_id = payable_id WHERE payable_type = 'Order'"
    execute 'DELETE FROM payments WHERE order_id IS NULL'

    remove_reference :payments, :payable, polymorphic: true, index: true
    change_column_null :payments, :order_id, false
  end

  def down
    raise ActiveRecord::IrreversibleMigration
  end
end
