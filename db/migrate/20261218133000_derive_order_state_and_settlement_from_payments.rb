# frozen_string_literal: true

class DeriveOrderStateAndSettlementFromPayments < ActiveRecord::Migration[8.1]
  def change
    remove_column :orders, :state, :string, null: false
    add_column :payments, :executed_at, :datetime
  end
end
