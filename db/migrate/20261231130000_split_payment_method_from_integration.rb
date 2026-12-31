# frozen_string_literal: true

class SplitPaymentMethodFromIntegration < ActiveRecord::Migration[8.1]
  def change
    rename_column :payments, :payment_method, :integration
    add_column :payments, :payment_method, :integer
    remove_column :payments, :espago_channel, :integer
  end
end
