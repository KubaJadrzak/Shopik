# frozen_string_literal: true

class RenameEspagoPaymentIdToEspagoChargeId < ActiveRecord::Migration[8.1]
  def change
    rename_column :payments, :espago_payment_id, :espago_charge_id
  end
end
