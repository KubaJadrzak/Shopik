# frozen_string_literal: true

class AddWalletTokenToPayments < ActiveRecord::Migration[8.1]
  def change
    add_column :payments, :wallet_token, :text
  end
end
