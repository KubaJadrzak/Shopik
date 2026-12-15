# frozen_string_literal: true

class RemoveSubscriptionsAndMemberships < ActiveRecord::Migration[8.1]
  def up
    execute "DELETE FROM payments WHERE payable_type = 'Subscription'"
    execute 'UPDATE payments SET cof = NULL WHERE cof = 1'
    execute "UPDATE saved_payment_methods SET state = 'CIT Verified' WHERE state = 'MIT Verified'"

    drop_table :subscriptions

    remove_column :users, :auto_renew
    remove_column :products, :membership_price
    remove_column :saved_payment_methods, :primary
  end

  def down
    raise ActiveRecord::IrreversibleMigration
  end
end
