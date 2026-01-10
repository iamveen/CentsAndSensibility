# frozen_string_literal: true

module Ledger
  class API
    class << self
      # === Accounts ===

      def create_account(name:, type:, currency: "USD")
        CreateAccount.new(name: name, type: type, currency: currency).call
      end

      def list_accounts(type: nil, active: true)
        scope = active ? Account.active : Account.all
        scope = scope.by_type(type) if type

        {
          accounts: scope.map do |account|
            {
              id: account.id,
              name: account.name,
              type: account.account_type,
              currency: account.currency,
              active: account.active,
              balance: account.balance
            }
          end
        }
      end

      def find_account(id)
        account = Account.find_by(id: id)

        return { error: "not_found" } unless account

        {
          account: {
            id: account.id,
            name: account.name,
            type: account.account_type,
            currency: account.currency,
            active: account.active,
            balance: account.balance
          }
        }
      end

      def account_balance(id, as_of: Date.current)
        AccountBalance.new(account_id: id, as_of: as_of).call
      end

      # === Journals (Transactions) ===

      def create_journal(date:, entries:, memo: nil)
        CreateJournal.new(date: date, entries: entries, memo: memo).call
      end

      def list_journals(from: nil, to: nil, account_id: nil, limit: 50)
        scope = Journal.includes(:entries).order(date: :desc)
        scope = scope.by_date_range(from, to)
        scope = scope.for_account(account_id) if account_id
        scope = scope.limit(limit)

        {
          journals: scope.map { |journal| serialize_journal(journal) }
        }
      end

      def find_journal(id)
        journal = Journal.includes(:entries).find_by(id: id)

        return { error: "not_found" } unless journal

        { journal: serialize_journal(journal) }
      end

      # === Reports ===

      def trial_balance(as_of: Date.current)
        TrialBalance.new(as_of: as_of).call
      end

      private

      def serialize_journal(journal)
        {
          id: journal.id,
          date: journal.date,
          memo: journal.memo,
          entries: journal.entries.map do |entry|
            {
              id: entry.id,
              account_id: entry.account_id,
              amount: entry.amount.to_s,
              type: entry.entry_type
            }
          end
        }
      end
    end
  end
end
