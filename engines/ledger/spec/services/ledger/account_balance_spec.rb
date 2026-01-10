# frozen_string_literal: true

require "rails_helper"

RSpec.describe Ledger::AccountBalance do
  let(:cash) { Ledger::Account.create!(name: "Cash", account_type: "asset") }
  let(:revenue) { Ledger::Account.create!(name: "Revenue", account_type: "income") }

  describe "#call" do
    context "when account exists" do
      it "returns the balance" do
        journal = Ledger::Journal.create!(date: Date.current)
        Ledger::Entry.create!(journal: journal, account: cash, amount: 100, entry_type: "debit")
        Ledger::Entry.create!(journal: journal, account: revenue, amount: 100, entry_type: "credit")

        service = described_class.new(account_id: cash.id)
        result = service.call

        expect(result[:balance]).to eq(100)
      end

      it "returns the as_of date" do
        service = described_class.new(account_id: cash.id, as_of: Date.new(2026, 6, 15))
        result = service.call

        expect(result[:as_of]).to eq(Date.new(2026, 6, 15))
      end

      it "defaults to current date" do
        service = described_class.new(account_id: cash.id)
        result = service.call

        expect(result[:as_of]).to eq(Date.current)
      end

      it "returns zero for account with no entries" do
        service = described_class.new(account_id: cash.id)
        result = service.call

        expect(result[:balance]).to eq(0)
      end

      context "with as_of date filtering" do
        before do
          old_journal = Ledger::Journal.create!(date: Date.new(2026, 1, 1))
          Ledger::Entry.create!(journal: old_journal, account: cash, amount: 100, entry_type: "debit")
          Ledger::Entry.create!(journal: old_journal, account: revenue, amount: 100, entry_type: "credit")

          new_journal = Ledger::Journal.create!(date: Date.new(2026, 6, 1))
          Ledger::Entry.create!(journal: new_journal, account: cash, amount: 50, entry_type: "debit")
          Ledger::Entry.create!(journal: new_journal, account: revenue, amount: 50, entry_type: "credit")
        end

        it "includes only entries up to as_of date" do
          service = described_class.new(account_id: cash.id, as_of: Date.new(2026, 3, 1))
          result = service.call

          expect(result[:balance]).to eq(100)
        end

        it "includes all entries when as_of is after all transactions" do
          service = described_class.new(account_id: cash.id, as_of: Date.new(2026, 12, 31))
          result = service.call

          expect(result[:balance]).to eq(150)
        end

        it "returns zero when as_of is before all transactions" do
          service = described_class.new(account_id: cash.id, as_of: Date.new(2025, 12, 31))
          result = service.call

          expect(result[:balance]).to eq(0)
        end
      end
    end

    context "when account does not exist" do
      it "returns error" do
        service = described_class.new(account_id: 99999)
        result = service.call

        expect(result[:error]).to eq("not_found")
      end
    end
  end
end
