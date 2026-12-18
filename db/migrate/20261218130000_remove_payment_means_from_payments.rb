# frozen_string_literal: true

class RemovePaymentMeansFromPayments < ActiveRecord::Migration[8.1]
  def change
    remove_column :payments, :payment_means, :text
  end
end
