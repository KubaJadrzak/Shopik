# frozen_string_literal: true

class RenameReturnStateToRefundState < ActiveRecord::Migration[8.1]
  def change
    rename_column :returns, :state, :refund_state
  end
end
