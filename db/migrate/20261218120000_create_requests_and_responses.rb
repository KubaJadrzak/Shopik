# frozen_string_literal: true

class CreateRequestsAndResponses < ActiveRecord::Migration[8.1]
  def change
    create_table :requests do |t|
      t.references :payment, null: false, foreign_key: { on_delete: :cascade }
      t.integer :action, null: false
      t.string :http_method, null: false
      t.string :path, null: false
      t.text :raw_body
      t.datetime :created_at, null: false
    end

    create_table :responses do |t|
      t.references :payment, null: false, foreign_key: { on_delete: :cascade }
      t.references :request, foreign_key: { on_delete: :cascade }, index: { unique: true }
      t.integer :http_status
      t.string :http_error
      t.text :raw_body
      t.datetime :created_at, null: false
    end

    remove_column :payments, :response, :string
  end
end
