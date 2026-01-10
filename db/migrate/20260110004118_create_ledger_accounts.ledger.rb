# frozen_string_literal: true

# This migration comes from ledger (originally 20260110000001)
class CreateLedgerAccounts < ActiveRecord::Migration[8.1]
  def change
    create_table :ledger_accounts do |t|
      t.string :name, null: false
      t.string :account_type, null: false
      t.string :currency, default: "USD"
      t.boolean :active, default: true

      t.timestamps
    end

    add_index :ledger_accounts, :name, unique: true
    add_index :ledger_accounts, :account_type
  end
end
