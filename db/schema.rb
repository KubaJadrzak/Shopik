# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_12_31_140000) do
  create_table "cards", force: :cascade do |t|
    t.integer "user_id", null: false
    t.string "company"
    t.string "last4"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "public_id", null: false
    t.string "first_name"
    t.string "last_name"
    t.integer "month", null: false
    t.integer "year", null: false
    t.string "card_identifier"
    t.string "espago_client_id", null: false
    t.index ["public_id"], name: "index_cards_on_public_id", unique: true
    t.index ["user_id", "card_identifier"], name: "index_cards_on_user_id_and_card_identifier", unique: true
    t.index ["user_id"], name: "index_cards_on_user_id"
  end

  create_table "cart_products", id: false, force: :cascade do |t|
    t.integer "user_id", null: false
    t.integer "product_id", null: false
    t.index ["product_id"], name: "index_cart_products_on_product_id"
    t.index ["user_id", "product_id"], name: "index_cart_products_on_user_id_and_product_id"
  end

  create_table "order_items", force: :cascade do |t|
    t.integer "order_id", null: false
    t.integer "product_id", null: false
    t.decimal "price", precision: 10, scale: 2, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["order_id"], name: "index_order_items_on_order_id"
    t.index ["product_id"], name: "index_order_items_on_product_id"
  end

  create_table "orders", force: :cascade do |t|
    t.integer "user_id", null: false
    t.string "public_id", null: false
    t.decimal "total_price", precision: 10, scale: 2, null: false
    t.datetime "ordered_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "cancelled_at"
    t.index ["public_id"], name: "index_orders_on_public_id", unique: true
    t.index ["user_id"], name: "index_orders_on_user_id"
  end

  create_table "payments", force: :cascade do |t|
    t.decimal "amount", precision: 10, scale: 2, null: false
    t.string "state", default: "new", null: false
    t.string "reject_reason"
    t.string "issuer_response_code"
    t.string "behaviour"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "public_id", null: false
    t.integer "card_id"
    t.integer "integration", null: false
    t.integer "cof"
    t.string "currency", default: "PLN", null: false
    t.integer "kind", null: false
    t.string "espago_charge_id"
    t.string "espago_client_id"
    t.string "card_identifier"
    t.string "transaction_id"
    t.string "espago_payment_token"
    t.integer "order_id", null: false
    t.datetime "settled_at"
    t.integer "payment_method"
    t.index ["card_id"], name: "index_payments_on_card_id"
    t.index ["card_identifier"], name: "index_payments_on_card_identifier"
    t.index ["order_id"], name: "index_payments_on_order_id"
    t.index ["public_id"], name: "index_payments_on_public_id", unique: true
    t.index ["state"], name: "index_payments_on_state"
  end

  create_table "products", force: :cascade do |t|
    t.string "title", null: false
    t.text "description", null: false
    t.decimal "price", precision: 10, scale: 2, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "image_filename"
  end

  create_table "requests", force: :cascade do |t|
    t.integer "payment_id", null: false
    t.integer "action", null: false
    t.string "http_method", null: false
    t.string "path", null: false
    t.text "raw_body"
    t.datetime "created_at", null: false
    t.index ["payment_id"], name: "index_requests_on_payment_id"
  end

  create_table "responses", force: :cascade do |t|
    t.integer "payment_id", null: false
    t.integer "request_id"
    t.integer "http_status"
    t.string "http_error"
    t.text "raw_body"
    t.datetime "created_at", null: false
    t.index ["payment_id"], name: "index_responses_on_payment_id"
    t.index ["request_id"], name: "index_responses_on_request_id", unique: true
  end

  create_table "return_items", force: :cascade do |t|
    t.integer "return_id", null: false
    t.integer "order_item_id", null: false
    t.index ["order_item_id"], name: "index_return_items_on_order_item_id"
    t.index ["return_id", "order_item_id"], name: "index_return_items_on_return_id_and_order_item_id", unique: true
    t.index ["return_id"], name: "index_return_items_on_return_id"
  end

  create_table "returns", force: :cascade do |t|
    t.integer "order_id", null: false
    t.string "public_id", null: false
    t.decimal "amount", precision: 10, scale: 2, null: false
    t.string "refund_state", default: "new", null: false
    t.string "espago_refund_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["order_id"], name: "index_returns_on_order_id"
    t.index ["public_id"], name: "index_returns_on_public_id", unique: true
  end

  create_table "users", force: :cascade do |t|
    t.string "email", default: "", null: false
    t.string "encrypted_password", default: "", null: false
    t.string "reset_password_token"
    t.datetime "reset_password_sent_at"
    t.datetime "remember_created_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["reset_password_token"], name: "index_users_on_reset_password_token", unique: true
  end

  add_foreign_key "cards", "users"
  add_foreign_key "cart_products", "products", on_delete: :cascade
  add_foreign_key "cart_products", "users", on_delete: :cascade
  add_foreign_key "order_items", "orders"
  add_foreign_key "order_items", "products"
  add_foreign_key "orders", "users"
  add_foreign_key "payments", "cards", on_delete: :nullify
  add_foreign_key "payments", "orders"
  add_foreign_key "requests", "payments", on_delete: :cascade
  add_foreign_key "responses", "payments", on_delete: :cascade
  add_foreign_key "responses", "requests", on_delete: :cascade
  add_foreign_key "return_items", "order_items"
  add_foreign_key "return_items", "returns"
  add_foreign_key "returns", "orders"
end
