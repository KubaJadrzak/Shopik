# frozen_string_literal: true

class DefaultPaymentsCurrencyToPln < ActiveRecord::Migration[8.1]
  def change
    change_column_default :payments, :currency, from: 'USD', to: 'PLN'
  end
end
