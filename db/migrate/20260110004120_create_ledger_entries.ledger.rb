# frozen_string_literal: true

# This migration comes from ledger (originally 20260110000003)
class CreateLedgerEntries < ActiveRecord::Migration[8.1]
  def change
    create_table :ledger_entries do |t|
      t.references :journal, null: false, foreign_key: { to_table: :ledger_journals }
      t.references :account, null: false, foreign_key: { to_table: :ledger_accounts }
      t.decimal :amount, precision: 15, scale: 2, null: false
      t.string :entry_type, null: false

      t.timestamps
    end

    add_index :ledger_entries, [:journal_id, :account_id]
  end
end
