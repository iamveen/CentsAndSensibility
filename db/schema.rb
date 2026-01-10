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

ActiveRecord::Schema[8.1].define(version: 2026_01_10_004120) do
  create_table "ledger_accounts", force: :cascade do |t|
    t.string "account_type", null: false
    t.boolean "active", default: true
    t.datetime "created_at", null: false
    t.string "currency", default: "USD"
    t.string "name", null: false
    t.datetime "updated_at", null: false
    t.index ["account_type"], name: "index_ledger_accounts_on_account_type"
    t.index ["name"], name: "index_ledger_accounts_on_name", unique: true
  end

  create_table "ledger_entries", force: :cascade do |t|
    t.integer "account_id", null: false
    t.decimal "amount", precision: 15, scale: 2, null: false
    t.datetime "created_at", null: false
    t.string "entry_type", null: false
    t.integer "journal_id", null: false
    t.datetime "updated_at", null: false
    t.index ["account_id"], name: "index_ledger_entries_on_account_id"
    t.index ["journal_id", "account_id"], name: "index_ledger_entries_on_journal_id_and_account_id"
    t.index ["journal_id"], name: "index_ledger_entries_on_journal_id"
  end

  create_table "ledger_journals", force: :cascade do |t|
    t.datetime "created_at", null: false
    t.date "date", null: false
    t.string "memo"
    t.datetime "updated_at", null: false
    t.index ["date"], name: "index_ledger_journals_on_date"
  end

  add_foreign_key "ledger_entries", "ledger_accounts", column: "account_id"
  add_foreign_key "ledger_entries", "ledger_journals", column: "journal_id"
end
