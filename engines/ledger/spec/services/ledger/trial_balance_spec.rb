# frozen_string_literal: true

require "rails_helper"

RSpec.describe Ledger::TrialBalance do
  let(:cash) { Ledger::Account.create!(name: "Cash", account_type: "asset") }
  let(:revenue) { Ledger::Account.create!(name: "Revenue", account_type: "income") }
  let(:expenses) { Ledger::Account.create!(name: "Expenses", account_type: "expense") }
  let(:accounts_payable) { Ledger::Account.create!(name: "Accounts Payable", account_type: "liability") }

  describe "#call" do
    context "with no transactions" do
      before do
        cash
        revenue
      end

      it "returns accounts with zero balances" do
        result = described_class.new.call

        expect(result[:accounts].length).to eq(2)
        expect(result[:accounts].all? { |a| a[:debit] == 0 && a[:credit] == 0 }).to be true
      end

      it "returns balanced totals" do
        result = described_class.new.call

        expect(result[:totals][:debit]).to eq(0)
        expect(result[:totals][:credit]).to eq(0)
        expect(result[:balanced]).to be true
      end
    end

    context "with transactions" do
      before do
        # Create a balanced journal: Cash 100 debit, Revenue 100 credit
        journal = Ledger::Journal.create!(date: Date.current)
        Ledger::Entry.create!(journal: journal, account: cash, amount: 100, entry_type: "debit")
        Ledger::Entry.create!(journal: journal, account: revenue, amount: 100, entry_type: "credit")
      end

      it "returns correct balances for debit-normal accounts" do
        result = described_class.new.call
        cash_data = result[:accounts].find { |a| a[:name] == "Cash" }

        expect(cash_data[:debit]).to eq(100)
        expect(cash_data[:credit]).to eq(0)
      end

      it "returns correct balances for credit-normal accounts" do
        result = described_class.new.call
        revenue_data = result[:accounts].find { |a| a[:name] == "Revenue" }

        expect(revenue_data[:debit]).to eq(0)
        expect(revenue_data[:credit]).to eq(100)
      end

      it "returns balanced totals" do
        result = described_class.new.call

        expect(result[:totals][:debit]).to eq(100)
        expect(result[:totals][:credit]).to eq(100)
        expect(result[:balanced]).to be true
      end
    end

    context "with complex transactions" do
      before do
        # Transaction 1: Cash 200 debit, Revenue 200 credit
        journal1 = Ledger::Journal.create!(date: Date.current)
        Ledger::Entry.create!(journal: journal1, account: cash, amount: 200, entry_type: "debit")
        Ledger::Entry.create!(journal: journal1, account: revenue, amount: 200, entry_type: "credit")

        # Transaction 2: Expenses 50 debit, Cash 50 credit
        journal2 = Ledger::Journal.create!(date: Date.current)
        Ledger::Entry.create!(journal: journal2, account: expenses, amount: 50, entry_type: "debit")
        Ledger::Entry.create!(journal: journal2, account: cash, amount: 50, entry_type: "credit")
      end

      it "calculates net balances correctly" do
        result = described_class.new.call

        cash_data = result[:accounts].find { |a| a[:name] == "Cash" }
        expect(cash_data[:debit]).to eq(150) # 200 - 50

        expenses_data = result[:accounts].find { |a| a[:name] == "Expenses" }
        expect(expenses_data[:debit]).to eq(50)

        revenue_data = result[:accounts].find { |a| a[:name] == "Revenue" }
        expect(revenue_data[:credit]).to eq(200)
      end

      it "remains balanced" do
        result = described_class.new.call

        expect(result[:totals][:debit]).to eq(result[:totals][:credit])
        expect(result[:balanced]).to be true
      end
    end

    context "with as_of date" do
      before do
        # Old transaction
        old_journal = Ledger::Journal.create!(date: Date.new(2026, 1, 1))
        Ledger::Entry.create!(journal: old_journal, account: cash, amount: 100, entry_type: "debit")
        Ledger::Entry.create!(journal: old_journal, account: revenue, amount: 100, entry_type: "credit")

        # New transaction
        new_journal = Ledger::Journal.create!(date: Date.new(2026, 6, 1))
        Ledger::Entry.create!(journal: new_journal, account: cash, amount: 50, entry_type: "debit")
        Ledger::Entry.create!(journal: new_journal, account: revenue, amount: 50, entry_type: "credit")
      end

      it "includes only transactions up to as_of date" do
        result = described_class.new(as_of: Date.new(2026, 3, 1)).call

        cash_data = result[:accounts].find { |a| a[:name] == "Cash" }
        expect(cash_data[:debit]).to eq(100)
      end

      it "includes all transactions when as_of is current" do
        result = described_class.new(as_of: Date.new(2026, 12, 31)).call

        cash_data = result[:accounts].find { |a| a[:name] == "Cash" }
        expect(cash_data[:debit]).to eq(150)
      end

      it "returns the as_of date in response" do
        as_of = Date.new(2026, 3, 1)
        result = described_class.new(as_of: as_of).call

        expect(result[:as_of]).to eq(as_of)
      end
    end

    context "with inactive accounts" do
      it "excludes inactive accounts" do
        cash
        inactive = Ledger::Account.create!(name: "Old Account", account_type: "asset", active: false)

        result = described_class.new.call

        account_names = result[:accounts].map { |a| a[:name] }
        expect(account_names).to include("Cash")
        expect(account_names).not_to include("Old Account")
      end
    end

    context "with all account types" do
      before do
        # Create accounts of each type
        equity = Ledger::Account.create!(name: "Equity", account_type: "equity")

        # Complex transaction
        journal = Ledger::Journal.create!(date: Date.current)
        Ledger::Entry.create!(journal: journal, account: cash, amount: 100, entry_type: "debit")
        Ledger::Entry.create!(journal: journal, account: expenses, amount: 20, entry_type: "debit")
        Ledger::Entry.create!(journal: journal, account: revenue, amount: 80, entry_type: "credit")
        Ledger::Entry.create!(journal: journal, account: accounts_payable, amount: 30, entry_type: "credit")
        Ledger::Entry.create!(journal: journal, account: equity, amount: 10, entry_type: "credit")
      end

      it "handles all account types correctly" do
        result = described_class.new.call

        expect(result[:balanced]).to be true
        expect(result[:totals][:debit]).to eq(120) # 100 + 20
        expect(result[:totals][:credit]).to eq(120) # 80 + 30 + 10
      end
    end

    it "includes account id and type in response" do
      cash
      result = described_class.new.call

      cash_data = result[:accounts].find { |a| a[:name] == "Cash" }
      expect(cash_data[:id]).to eq(cash.id)
      expect(cash_data[:type]).to eq("asset")
    end
  end
end
