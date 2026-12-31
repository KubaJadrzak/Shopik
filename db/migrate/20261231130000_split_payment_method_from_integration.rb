# frozen_string_literal: true

class SplitPaymentMethodFromIntegration < ActiveRecord::Migration[8.1]
  # SQLite can't turn foreign keys off inside a transaction, so rebuilding `payments` there would delete every request and response.
  disable_ddl_transaction!

  def change
    rename_column :payments, :payment_method, :integration
    add_column :payments, :payment_method, :integer
    remove_column :payments, :espago_channel, :integer
  end
end
