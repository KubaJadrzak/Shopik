# frozen_string_literal: true

class RenameWalletTokenToPaymentMeansOnPayments < ActiveRecord::Migration[8.1]
  def change
    rename_column :payments, :wallet_token, :payment_means
  end
end
