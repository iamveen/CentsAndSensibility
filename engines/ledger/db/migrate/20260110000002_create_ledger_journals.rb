# frozen_string_literal: true

class CreateLedgerJournals < ActiveRecord::Migration[8.1]
  def change
    create_table :ledger_journals do |t|
      t.date :date, null: false
      t.string :memo

      t.timestamps
    end

    add_index :ledger_journals, :date
  end
end
