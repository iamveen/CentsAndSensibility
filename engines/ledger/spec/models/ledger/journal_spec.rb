# frozen_string_literal: true

require "rails_helper"

RSpec.describe Ledger::Journal do
  let(:cash) { Ledger::Account.create!(name: "Cash", account_type: "asset") }
  let(:revenue) { Ledger::Account.create!(name: "Revenue", account_type: "income") }

  describe "validations" do
    it "is valid with a date" do
      journal = described_class.new(date: Date.current)
      expect(journal).to be_valid
    end

    it "requires a date" do
      journal = described_class.new
      expect(journal).not_to be_valid
      expect(journal.errors[:date]).to include("can't be blank")
    end

    it "allows a nil memo" do
      journal = described_class.new(date: Date.current, memo: nil)
      expect(journal).to be_valid
    end

    context "when entries are present" do
      it "is valid when entries balance" do
        journal = described_class.new(date: Date.current)
        journal.entries.build(account: cash, amount: 100, entry_type: "debit")
        journal.entries.build(account: revenue, amount: 100, entry_type: "credit")
        expect(journal).to be_valid
      end

      it "is invalid when entries do not balance" do
        journal = described_class.new(date: Date.current)
        journal.entries.build(account: cash, amount: 100, entry_type: "debit")
        journal.entries.build(account: revenue, amount: 50, entry_type: "credit")
        expect(journal).not_to be_valid
        expect(journal.errors[:base]).to include(/must balance/)
      end
    end
  end

  describe "associations" do
    it "has many entries" do
      journal = described_class.create!(date: Date.current)
      entry1 = Ledger::Entry.create!(journal: journal, account: cash, amount: 100, entry_type: "debit")
      entry2 = Ledger::Entry.create!(journal: journal, account: revenue, amount: 100, entry_type: "credit")

      expect(journal.entries).to contain_exactly(entry1, entry2)
    end

    it "destroys entries when destroyed" do
      journal = described_class.create!(date: Date.current)
      Ledger::Entry.create!(journal: journal, account: cash, amount: 100, entry_type: "debit")
      Ledger::Entry.create!(journal: journal, account: revenue, amount: 100, entry_type: "credit")

      expect { journal.destroy }.to change(Ledger::Entry, :count).by(-2)
    end
  end

  describe "scopes" do
    before do
      described_class.create!(date: Date.new(2026, 1, 1))
      described_class.create!(date: Date.new(2026, 1, 15))
      described_class.create!(date: Date.new(2026, 2, 1))
    end

    describe ".by_date_range" do
      it "filters by from date" do
        journals = described_class.by_date_range(Date.new(2026, 1, 10), nil)
        expect(journals.pluck(:date)).to contain_exactly(Date.new(2026, 1, 15), Date.new(2026, 2, 1))
      end

      it "filters by to date" do
        journals = described_class.by_date_range(nil, Date.new(2026, 1, 20))
        expect(journals.pluck(:date)).to contain_exactly(Date.new(2026, 1, 1), Date.new(2026, 1, 15))
      end

      it "filters by both dates" do
        journals = described_class.by_date_range(Date.new(2026, 1, 10), Date.new(2026, 1, 20))
        expect(journals.pluck(:date)).to contain_exactly(Date.new(2026, 1, 15))
      end

      it "returns all when no dates provided" do
        journals = described_class.by_date_range(nil, nil)
        expect(journals.count).to eq(3)
      end
    end

    describe ".for_account" do
      it "returns journals with entries for the specified account" do
        journal_with_cash = described_class.create!(date: Date.current)
        Ledger::Entry.create!(journal: journal_with_cash, account: cash, amount: 100, entry_type: "debit")
        Ledger::Entry.create!(journal: journal_with_cash, account: revenue, amount: 100, entry_type: "credit")

        journal_without_cash = described_class.create!(date: Date.current)
        other_account = Ledger::Account.create!(name: "Bank", account_type: "asset")
        Ledger::Entry.create!(journal: journal_without_cash, account: other_account, amount: 50, entry_type: "debit")
        Ledger::Entry.create!(journal: journal_without_cash, account: revenue, amount: 50, entry_type: "credit")

        expect(described_class.for_account(cash.id)).to contain_exactly(journal_with_cash)
      end
    end
  end

  describe "#total_debits" do
    it "sums all debit entries" do
      journal = described_class.new(date: Date.current)
      journal.entries.build(account: cash, amount: 100, entry_type: "debit")
      journal.entries.build(account: revenue, amount: 100, entry_type: "credit")

      expect(journal.total_debits).to eq(100)
    end

    it "returns zero when no debits" do
      journal = described_class.new(date: Date.current)
      expect(journal.total_debits).to eq(0)
    end
  end

  describe "#total_credits" do
    it "sums all credit entries" do
      journal = described_class.new(date: Date.current)
      journal.entries.build(account: cash, amount: 100, entry_type: "debit")
      journal.entries.build(account: revenue, amount: 100, entry_type: "credit")

      expect(journal.total_credits).to eq(100)
    end

    it "returns zero when no credits" do
      journal = described_class.new(date: Date.current)
      expect(journal.total_credits).to eq(0)
    end
  end

  describe "#balanced?" do
    it "returns true when debits equal credits" do
      journal = described_class.new(date: Date.current)
      journal.entries.build(account: cash, amount: 100, entry_type: "debit")
      journal.entries.build(account: revenue, amount: 100, entry_type: "credit")

      expect(journal.balanced?).to be true
    end

    it "returns false when debits do not equal credits" do
      journal = described_class.new(date: Date.current)
      journal.entries.build(account: cash, amount: 100, entry_type: "debit")
      journal.entries.build(account: revenue, amount: 50, entry_type: "credit")

      expect(journal.balanced?).to be false
    end

    it "returns true when no entries" do
      journal = described_class.new(date: Date.current)
      expect(journal.balanced?).to be true
    end
  end
end
