# frozen_string_literal: true

class RemoveKindFromPayments < ActiveRecord::Migration[8.1]
  # SQLite can't turn foreign keys off inside a transaction, so rebuilding `payments` there would delete every request and response.
  disable_ddl_transaction!

  def change
    remove_column :payments, :kind, :integer
  end
end
