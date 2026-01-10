# frozen_string_literal: true

require "rails_helper"

RSpec.describe Ledger::Entry do
  let(:cash) { Ledger::Account.create!(name: "Cash", account_type: "asset") }
  let(:journal) { Ledger::Journal.create!(date: Date.current) }

  describe "validations" do
    it "is valid with valid attributes" do
      entry = described_class.new(
        journal: journal,
        account: cash,
        amount: 100,
        entry_type: "debit"
      )
      expect(entry).to be_valid
    end

    it "requires an amount" do
      entry = described_class.new(journal: journal, account: cash, entry_type: "debit")
      expect(entry).not_to be_valid
      expect(entry.errors[:amount]).to include("can't be blank")
    end

    it "requires amount to be greater than zero" do
      entry = described_class.new(journal: journal, account: cash, amount: 0, entry_type: "debit")
      expect(entry).not_to be_valid
      expect(entry.errors[:amount]).to include("must be greater than 0")
    end

    it "requires amount to be positive" do
      entry = described_class.new(journal: journal, account: cash, amount: -100, entry_type: "debit")
      expect(entry).not_to be_valid
      expect(entry.errors[:amount]).to include("must be greater than 0")
    end

    it "requires an entry_type" do
      entry = described_class.new(journal: journal, account: cash, amount: 100)
      expect(entry).not_to be_valid
      expect(entry.errors[:entry_type]).to include("can't be blank")
    end

    it "requires a valid entry_type" do
      entry = described_class.new(journal: journal, account: cash, amount: 100, entry_type: "invalid")
      expect(entry).not_to be_valid
      expect(entry.errors[:entry_type]).to include("is not included in the list")
    end

    it "accepts 'debit' as entry_type" do
      entry = described_class.new(journal: journal, account: cash, amount: 100, entry_type: "debit")
      expect(entry).to be_valid
    end

    it "accepts 'credit' as entry_type" do
      entry = described_class.new(journal: journal, account: cash, amount: 100, entry_type: "credit")
      expect(entry).to be_valid
    end
  end

  describe "associations" do
    it "belongs to a journal" do
      entry = described_class.new(journal: journal, account: cash, amount: 100, entry_type: "debit")
      expect(entry.journal).to eq(journal)
    end

    it "belongs to an account" do
      entry = described_class.new(journal: journal, account: cash, amount: 100, entry_type: "debit")
      expect(entry.account).to eq(cash)
    end
  end

  describe "scopes" do
    let(:revenue) { Ledger::Account.create!(name: "Revenue", account_type: "income") }

    before do
      described_class.create!(journal: journal, account: cash, amount: 100, entry_type: "debit")
      described_class.create!(journal: journal, account: revenue, amount: 100, entry_type: "credit")
    end

    describe ".debits" do
      it "returns only debit entries" do
        expect(described_class.debits.count).to eq(1)
        expect(described_class.debits.first.entry_type).to eq("debit")
      end
    end

    describe ".credits" do
      it "returns only credit entries" do
        expect(described_class.credits.count).to eq(1)
        expect(described_class.credits.first.entry_type).to eq("credit")
      end
    end
  end

  describe "#debit?" do
    it "returns true for debit entries" do
      entry = described_class.new(entry_type: "debit")
      expect(entry.debit?).to be true
    end

    it "returns false for credit entries" do
      entry = described_class.new(entry_type: "credit")
      expect(entry.debit?).to be false
    end
  end

  describe "#credit?" do
    it "returns true for credit entries" do
      entry = described_class.new(entry_type: "credit")
      expect(entry.credit?).to be true
    end

    it "returns false for debit entries" do
      entry = described_class.new(entry_type: "debit")
      expect(entry.credit?).to be false
    end
  end
end
