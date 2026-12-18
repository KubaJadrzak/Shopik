# frozen_string_literal: true

class RenameUuidToPublicId < ActiveRecord::Migration[8.1]
  def change
    rename_column :orders, :uuid, :public_id
    rename_column :payments, :uuid, :public_id
    rename_column :saved_payment_methods, :uuid, :public_id
  end
end
