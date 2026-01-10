# frozen_string_literal: true

module Ledger
  class Account < ApplicationRecord
    ACCOUNT_TYPES = %w[asset liability equity income expense].freeze
    DEBIT_NORMAL_TYPES = %w[asset expense].freeze
    CREDIT_NORMAL_TYPES = %w[liability equity income].freeze

    has_many :entries, dependent: :restrict_with_error

    validates :name, presence: true, uniqueness: true
    validates :account_type, presence: true, inclusion: { in: ACCOUNT_TYPES }
    validates :currency, presence: true

    scope :active, -> { where(active: true) }
    scope :by_type, ->(type) { where(account_type: type) }

    def debit_normal?
      DEBIT_NORMAL_TYPES.include?(account_type)
    end

    def credit_normal?
      CREDIT_NORMAL_TYPES.include?(account_type)
    end

    def balance(as_of: Date.current)
      debits = entries.joins(:journal)
                      .where("ledger_journals.date <= ?", as_of)
                      .where(entry_type: "debit")
                      .sum(:amount)

      credits = entries.joins(:journal)
                       .where("ledger_journals.date <= ?", as_of)
                       .where(entry_type: "credit")
                       .sum(:amount)

      if debit_normal?
        debits - credits
      else
        credits - debits
      end
    end
  end
end
