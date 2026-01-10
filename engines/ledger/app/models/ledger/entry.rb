# frozen_string_literal: true

module Ledger
  class Entry < ApplicationRecord
    ENTRY_TYPES = %w[debit credit].freeze

    belongs_to :journal
    belongs_to :account

    validates :amount, presence: true, numericality: { greater_than: 0 }
    validates :entry_type, presence: true, inclusion: { in: ENTRY_TYPES }

    scope :debits, -> { where(entry_type: "debit") }
    scope :credits, -> { where(entry_type: "credit") }

    def debit?
      entry_type == "debit"
    end

    def credit?
      entry_type == "credit"
    end
  end
end
