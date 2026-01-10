# frozen_string_literal: true

require "rails_helper"

RSpec.describe Ledger::API do
  describe ".create_account" do
    it "delegates to CreateAccount service" do
      result = described_class.create_account(name: "Cash", type: "asset")

      expect(result[:success]).to be true
      expect(result[:account][:name]).to eq("Cash")
    end

    it "accepts currency parameter" do
      result = described_class.create_account(name: "Euro", type: "asset", currency: "EUR")

      expect(result[:account][:currency]).to eq("EUR")
    end
  end

  describe ".list_accounts" do
    before do
      Ledger::Account.create!(name: "Cash", account_type: "asset", active: true)
      Ledger::Account.create!(name: "Revenue", account_type: "income", active: true)
      Ledger::Account.create!(name: "Old", account_type: "asset", active: false)
    end

    it "returns active accounts by default" do
      result = described_class.list_accounts

      expect(result[:accounts].length).to eq(2)
      expect(result[:accounts].map { |a| a[:name] }).to contain_exactly("Cash", "Revenue")
    end

    it "filters by type" do
      result = described_class.list_accounts(type: "asset")

      expect(result[:accounts].length).to eq(1)
      expect(result[:accounts].first[:name]).to eq("Cash")
    end

    it "includes inactive accounts when specified" do
      result = described_class.list_accounts(active: false)

      expect(result[:accounts].length).to eq(3)
    end

    it "includes balance in account data" do
      result = described_class.list_accounts

      expect(result[:accounts].first).to have_key(:balance)
    end
  end

  describe ".find_account" do
    let!(:account) { Ledger::Account.create!(name: "Cash", account_type: "asset") }

    it "returns account data" do
      result = described_class.find_account(account.id)

      expect(result[:account][:id]).to eq(account.id)
      expect(result[:account][:name]).to eq("Cash")
      expect(result[:account][:type]).to eq("asset")
    end

    it "includes balance" do
      result = described_class.find_account(account.id)

      expect(result[:account]).to have_key(:balance)
    end

    it "returns error for non-existent account" do
      result = described_class.find_account(99999)

      expect(result[:error]).to eq("not_found")
    end
  end

  describe ".account_balance" do
    let!(:cash) { Ledger::Account.create!(name: "Cash", account_type: "asset") }
    let!(:revenue) { Ledger::Account.create!(name: "Revenue", account_type: "income") }

    before do
      journal = Ledger::Journal.create!(date: Date.current)
      Ledger::Entry.create!(journal: journal, account: cash, amount: 100, entry_type: "debit")
      Ledger::Entry.create!(journal: journal, account: revenue, amount: 100, entry_type: "credit")
    end

    it "returns account balance" do
      result = described_class.account_balance(cash.id)

      expect(result[:balance]).to eq(100)
    end

    it "accepts as_of parameter" do
      result = described_class.account_balance(cash.id, as_of: Date.current - 1.day)

      expect(result[:balance]).to eq(0)
      expect(result[:as_of]).to eq(Date.current - 1.day)
    end
  end

  describe ".create_journal" do
    let!(:cash) { Ledger::Account.create!(name: "Cash", account_type: "asset") }
    let!(:revenue) { Ledger::Account.create!(name: "Revenue", account_type: "income") }

    it "creates a journal with entries" do
      entries = [
        { account_id: cash.id, amount: 100, type: "debit" },
        { account_id: revenue.id, amount: 100, type: "credit" }
      ]

      result = described_class.create_journal(date: Date.current, entries: entries, memo: "Test")

      expect(result[:success]).to be true
      expect(result[:journal][:memo]).to eq("Test")
      expect(result[:journal][:entries].length).to eq(2)
    end

    it "returns errors for invalid journal" do
      entries = [
        { account_id: cash.id, amount: 100, type: "debit" },
        { account_id: revenue.id, amount: 50, type: "credit" }
      ]

      result = described_class.create_journal(date: Date.current, entries: entries)

      expect(result[:success]).to be false
      expect(result[:errors]).to be_present
    end
  end

  describe ".list_journals" do
    let!(:cash) { Ledger::Account.create!(name: "Cash", account_type: "asset") }
    let!(:revenue) { Ledger::Account.create!(name: "Revenue", account_type: "income") }

    before do
      # Create journals on different dates
      [Date.new(2026, 1, 1), Date.new(2026, 1, 15), Date.new(2026, 2, 1)].each do |date|
        journal = Ledger::Journal.create!(date: date)
        Ledger::Entry.create!(journal: journal, account: cash, amount: 100, entry_type: "debit")
        Ledger::Entry.create!(journal: journal, account: revenue, amount: 100, entry_type: "credit")
      end
    end

    it "returns journals ordered by date descending" do
      result = described_class.list_journals

      dates = result[:journals].map { |j| j[:date] }
      expect(dates).to eq(dates.sort.reverse)
    end

    it "filters by date range" do
      result = described_class.list_journals(from: Date.new(2026, 1, 10), to: Date.new(2026, 1, 20))

      expect(result[:journals].length).to eq(1)
    end

    it "filters by account_id" do
      other_account = Ledger::Account.create!(name: "Bank", account_type: "asset")
      other_journal = Ledger::Journal.create!(date: Date.current)
      Ledger::Entry.create!(journal: other_journal, account: other_account, amount: 50, entry_type: "debit")
      Ledger::Entry.create!(journal: other_journal, account: revenue, amount: 50, entry_type: "credit")

      result = described_class.list_journals(account_id: other_account.id)

      expect(result[:journals].length).to eq(1)
    end

    it "respects limit parameter" do
      result = described_class.list_journals(limit: 2)

      expect(result[:journals].length).to eq(2)
    end

    it "includes entries in journal data" do
      result = described_class.list_journals

      expect(result[:journals].first[:entries]).to be_present
    end
  end

  describe ".find_journal" do
    let!(:cash) { Ledger::Account.create!(name: "Cash", account_type: "asset") }
    let!(:revenue) { Ledger::Account.create!(name: "Revenue", account_type: "income") }
    let!(:journal) do
      j = Ledger::Journal.create!(date: Date.current, memo: "Test transaction")
      Ledger::Entry.create!(journal: j, account: cash, amount: 100, entry_type: "debit")
      Ledger::Entry.create!(journal: j, account: revenue, amount: 100, entry_type: "credit")
      j
    end

    it "returns journal with entries" do
      result = described_class.find_journal(journal.id)

      expect(result[:journal][:id]).to eq(journal.id)
      expect(result[:journal][:memo]).to eq("Test transaction")
      expect(result[:journal][:entries].length).to eq(2)
    end

    it "returns error for non-existent journal" do
      result = described_class.find_journal(99999)

      expect(result[:error]).to eq("not_found")
    end
  end

  describe ".trial_balance" do
    let!(:cash) { Ledger::Account.create!(name: "Cash", account_type: "asset") }
    let!(:revenue) { Ledger::Account.create!(name: "Revenue", account_type: "income") }

    before do
      journal = Ledger::Journal.create!(date: Date.current)
      Ledger::Entry.create!(journal: journal, account: cash, amount: 100, entry_type: "debit")
      Ledger::Entry.create!(journal: journal, account: revenue, amount: 100, entry_type: "credit")
    end

    it "returns trial balance report" do
      result = described_class.trial_balance

      expect(result[:accounts]).to be_present
      expect(result[:totals]).to be_present
      expect(result[:balanced]).to be true
    end

    it "accepts as_of parameter" do
      result = described_class.trial_balance(as_of: Date.current - 1.day)

      expect(result[:as_of]).to eq(Date.current - 1.day)
      expect(result[:totals][:debit]).to eq(0)
    end

    it "returns balanced totals" do
      result = described_class.trial_balance

      expect(result[:totals][:debit]).to eq(result[:totals][:credit])
    end
  end
end
