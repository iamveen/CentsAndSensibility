# frozen_string_literal: true

module Ledger
  class TrialBalance
    def initialize(as_of: Date.current)
      @as_of = as_of
    end

    def call
      accounts = Account.active.includes(:entries)

      account_data = accounts.map do |account|
        balance = account.balance(as_of: @as_of)
        debit = balance.positive? && account.debit_normal? ? balance.abs : (balance.negative? && account.credit_normal? ? balance.abs : 0)
        credit = balance.positive? && account.credit_normal? ? balance.abs : (balance.negative? && account.debit_normal? ? balance.abs : 0)

        if account.debit_normal?
          debit = balance >= 0 ? balance : 0
          credit = balance < 0 ? balance.abs : 0
        else
          credit = balance >= 0 ? balance : 0
          debit = balance < 0 ? balance.abs : 0
        end

        {
          id: account.id,
          name: account.name,
          type: account.account_type,
          debit: debit,
          credit: credit
        }
      end

      total_debits = account_data.sum { |a| a[:debit] }
      total_credits = account_data.sum { |a| a[:credit] }

      {
        accounts: account_data,
        totals: {
          debit: total_debits,
          credit: total_credits
        },
        as_of: @as_of,
        balanced: total_debits == total_credits
      }
    end
  end
end
