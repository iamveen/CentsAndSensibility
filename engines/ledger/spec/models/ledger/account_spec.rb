# frozen_string_literal: true

require "rails_helper"

RSpec.describe Ledger::Account do
  describe "validations" do
    it "is valid with valid attributes" do
      account = described_class.new(name: "Cash", account_type: "asset")
      expect(account).to be_valid
    end

    it "requires a name" do
      account = described_class.new(account_type: "asset")
      expect(account).not_to be_valid
      expect(account.errors[:name]).to include("can't be blank")
    end

    it "requires a unique name" do
      described_class.create!(name: "Cash", account_type: "asset")
      duplicate = described_class.new(name: "Cash", account_type: "asset")
      expect(duplicate).not_to be_valid
      expect(duplicate.errors[:name]).to include("has already been taken")
    end

    it "requires an account_type" do
      account = described_class.new(name: "Cash")
      expect(account).not_to be_valid
      expect(account.errors[:account_type]).to include("can't be blank")
    end

    it "requires a valid account_type" do
      account = described_class.new(name: "Cash", account_type: "invalid")
      expect(account).not_to be_valid
      expect(account.errors[:account_type]).to include("is not included in the list")
    end

    described_class::ACCOUNT_TYPES.each do |type|
      it "accepts '#{type}' as a valid account_type" do
        account = described_class.new(name: "Test", account_type: type)
        expect(account).to be_valid
      end
    end
  end

  describe "defaults" do
    it "defaults currency to USD" do
      account = described_class.new(name: "Cash", account_type: "asset")
      expect(account.currency).to eq("USD")
    end

    it "defaults active to true" do
      account = described_class.new(name: "Cash", account_type: "asset")
      expect(account.active).to be true
    end
  end

  describe "scopes" do
    before do
      described_class.create!(name: "Cash", account_type: "asset", active: true)
      described_class.create!(name: "Old Account", account_type: "asset", active: false)
      described_class.create!(name: "Revenue", account_type: "income", active: true)
    end

    describe ".active" do
      it "returns only active accounts" do
        expect(described_class.active.pluck(:name)).to contain_exactly("Cash", "Revenue")
      end
    end

    describe ".by_type" do
      it "returns accounts of specified type" do
        expect(described_class.by_type("asset").pluck(:name)).to contain_exactly("Cash", "Old Account")
      end
    end
  end

  describe "#debit_normal?" do
    it "returns true for asset accounts" do
      account = described_class.new(account_type: "asset")
      expect(account.debit_normal?).to be true
    end

    it "returns true for expense accounts" do
      account = described_class.new(account_type: "expense")
      expect(account.debit_normal?).to be true
    end

    it "returns false for liability accounts" do
      account = described_class.new(account_type: "liability")
      expect(account.debit_normal?).to be false
    end

    it "returns false for equity accounts" do
      account = described_class.new(account_type: "equity")
      expect(account.debit_normal?).to be false
    end

    it "returns false for income accounts" do
      account = described_class.new(account_type: "income")
      expect(account.debit_normal?).to be false
    end
  end

  describe "#credit_normal?" do
    it "returns true for liability accounts" do
      account = described_class.new(account_type: "liability")
      expect(account.credit_normal?).to be true
    end

    it "returns true for equity accounts" do
      account = described_class.new(account_type: "equity")
      expect(account.credit_normal?).to be true
    end

    it "returns true for income accounts" do
      account = described_class.new(account_type: "income")
      expect(account.credit_normal?).to be true
    end

    it "returns false for asset accounts" do
      account = described_class.new(account_type: "asset")
      expect(account.credit_normal?).to be false
    end

    it "returns false for expense accounts" do
      account = described_class.new(account_type: "expense")
      expect(account.credit_normal?).to be false
    end
  end

  describe "#balance" do
    let(:cash) { described_class.create!(name: "Cash", account_type: "asset") }
    let(:revenue) { described_class.create!(name: "Revenue", account_type: "income") }
    let(:expenses) { described_class.create!(name: "Expenses", account_type: "expense") }

    context "with no entries" do
      it "returns zero" do
        expect(cash.balance).to eq(0)
      end
    end

    context "for debit-normal accounts (assets, expenses)" do
      it "returns debits minus credits" do
        journal = Ledger::Journal.create!(date: Date.current)
        Ledger::Entry.create!(journal: journal, account: cash, amount: 100, entry_type: "debit")
        Ledger::Entry.create!(journal: journal, account: revenue, amount: 100, entry_type: "credit")

        expect(cash.balance).to eq(100)
      end

      it "returns negative when credits exceed debits" do
        journal = Ledger::Journal.create!(date: Date.current)
        Ledger::Entry.create!(journal: journal, account: cash, amount: 50, entry_type: "credit")
        Ledger::Entry.create!(journal: journal, account: expenses, amount: 50, entry_type: "debit")

        expect(cash.balance).to eq(-50)
      end
    end

    context "for credit-normal accounts (liabilities, equity, income)" do
      it "returns credits minus debits" do
        journal = Ledger::Journal.create!(date: Date.current)
        Ledger::Entry.create!(journal: journal, account: cash, amount: 100, entry_type: "debit")
        Ledger::Entry.create!(journal: journal, account: revenue, amount: 100, entry_type: "credit")

        expect(revenue.balance).to eq(100)
      end
    end

    context "with as_of date" do
      it "only includes entries up to the specified date" do
        old_journal = Ledger::Journal.create!(date: Date.current - 10.days)
        Ledger::Entry.create!(journal: old_journal, account: cash, amount: 100, entry_type: "debit")
        Ledger::Entry.create!(journal: old_journal, account: revenue, amount: 100, entry_type: "credit")

        new_journal = Ledger::Journal.create!(date: Date.current)
        Ledger::Entry.create!(journal: new_journal, account: cash, amount: 50, entry_type: "debit")
        Ledger::Entry.create!(journal: new_journal, account: revenue, amount: 50, entry_type: "credit")

        expect(cash.balance(as_of: Date.current - 5.days)).to eq(100)
        expect(cash.balance(as_of: Date.current)).to eq(150)
      end
    end
  end
end
