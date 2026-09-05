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

ActiveRecord::Schema[8.1].define(version: 2026_09_05_000003) do
  create_table "api_keys", force: :cascade do |t|
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "last_used_at"
    t.string "name", default: "default", null: false
    t.string "token", null: false
    t.datetime "updated_at", null: false
    t.integer "user_id", null: false
    t.index ["token"], name: "index_api_keys_on_token", unique: true
    t.index ["user_id"], name: "index_api_keys_on_user_id"
  end

  create_table "compilations", force: :cascade do |t|
    t.integer "api_key_id"
    t.datetime "created_at", null: false
    t.string "ip"
    t.string "kind", default: "api", null: false
    t.boolean "ok", null: false
    t.integer "source_length", null: false
    t.datetime "updated_at", null: false
    t.integer "user_id", null: false
    t.index ["api_key_id"], name: "index_compilations_on_api_key_id"
    t.index ["created_at"], name: "index_compilations_on_created_at"
    t.index ["user_id"], name: "index_compilations_on_user_id"
  end

  create_table "users", force: :cascade do |t|
    t.integer "compilations_count", default: 0, null: false
    t.datetime "created_at", null: false
    t.string "email", null: false
    t.string "name"
    t.string "password_digest", null: false
    t.integer "period_compilations_count", default: 0, null: false
    t.datetime "period_reset_at"
    t.string "plan", default: "free", null: false
    t.string "stripe_customer_id"
    t.string "stripe_subscription_id"
    t.string "subscription_status", default: "active"
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["stripe_customer_id"], name: "index_users_on_stripe_customer_id", unique: true
  end

  add_foreign_key "api_keys", "users"
  add_foreign_key "compilations", "api_keys"
  add_foreign_key "compilations", "users"
end
