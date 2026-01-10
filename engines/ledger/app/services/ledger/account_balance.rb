# frozen_string_literal: true

module Ledger
  class AccountBalance
    def initialize(account_id:, as_of: Date.current)
      @account_id = account_id
      @as_of = as_of
    end

    def call
      account = Account.find_by(id: @account_id)

      return { error: "not_found" } unless account

      {
        balance: account.balance(as_of: @as_of),
        as_of: @as_of
      }
    end
  end
end
