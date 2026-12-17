# frozen_string_literal: true

class RenameSavedPaymentMethodsToCards < ActiveRecord::Migration[8.1]
  def change
    rename_table :saved_payment_methods, :cards
    rename_column :payments, :saved_payment_method_id, :card_id
  end
end
