# frozen_string_literal: true

class ReplaceExecutedAtWithSettledAtOnPayments < ActiveRecord::Migration[8.1]
  def change
    remove_column :payments, :executed_at, :datetime
    add_column :payments, :settled_at, :datetime
  end
end
