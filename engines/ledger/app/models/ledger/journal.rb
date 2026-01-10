# frozen_string_literal: true

module Ledger
  class Journal < ApplicationRecord
    has_many :entries, dependent: :destroy

    validates :date, presence: true
    validate :entries_must_balance, if: -> { entries.any? }

    accepts_nested_attributes_for :entries

    scope :by_date_range, ->(from, to) {
      scope = all
      scope = scope.where("date >= ?", from) if from
      scope = scope.where("date <= ?", to) if to
      scope
    }

    scope :for_account, ->(account_id) {
      joins(:entries).where(ledger_entries: { account_id: account_id }).distinct
    }

    def total_debits
      entries.select { |e| e.entry_type == "debit" }.sum(&:amount)
    end

    def total_credits
      entries.select { |e| e.entry_type == "credit" }.sum(&:amount)
    end

    def balanced?
      total_debits == total_credits
    end

    private

    def entries_must_balance
      return if balanced?

      errors.add(:base, "Journal entries must balance. Debits: #{total_debits}, Credits: #{total_credits}")
    end
  end
end
