# frozen_string_literal: true

class RemoveShippingAddressAndEmailFromOrders < ActiveRecord::Migration[8.1]
  def change
    remove_column :orders, :shipping_address, :text, null: false
    remove_column :orders, :email, :string, null: false
  end
end
