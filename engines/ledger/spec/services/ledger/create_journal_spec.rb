# frozen_string_literal: true

require "rails_helper"

RSpec.describe Ledger::CreateJournal do
  let(:cash) { Ledger::Account.create!(name: "Cash", account_type: "asset") }
  let(:revenue) { Ledger::Account.create!(name: "Revenue", account_type: "income") }
  let(:expenses) { Ledger::Account.create!(name: "Expenses", account_type: "expense") }

  describe "#call" do
    context "with valid balanced entries" do
      let(:entries) do
        [
          { account_id: cash.id, amount: 100, type: "debit" },
          { account_id: revenue.id, amount: 100, type: "credit" }
        ]
      end

      it "creates a journal" do
        service = described_class.new(date: Date.current, entries: entries)

        expect { service.call }.to change(Ledger::Journal, :count).by(1)
      end

      it "creates entries" do
        service = described_class.new(date: Date.current, entries: entries)

        expect { service.call }.to change(Ledger::Entry, :count).by(2)
      end

      it "returns success with journal data" do
        service = described_class.new(date: Date.current, memo: "Test transaction", entries: entries)
        result = service.call

        expect(result[:success]).to be true
        expect(result[:journal][:date]).to eq(Date.current)
        expect(result[:journal][:memo]).to eq("Test transaction")
        expect(result[:journal][:entries].length).to eq(2)
      end

      it "serializes entry data correctly" do
        service = described_class.new(date: Date.current, entries: entries)
        result = service.call

        debit_entry = result[:journal][:entries].find { |e| e[:type] == "debit" }
        expect(debit_entry[:account_id]).to eq(cash.id)
        expect(debit_entry[:amount]).to eq("100.0")
      end

      it "works with nil memo" do
        service = described_class.new(date: Date.current, entries: entries)
        result = service.call

        expect(result[:success]).to be true
        expect(result[:journal][:memo]).to be_nil
      end
    end

    context "with multiple entries" do
      it "creates compound journal entries" do
        entries = [
          { account_id: cash.id, amount: 100, type: "debit" },
          { account_id: revenue.id, amount: 60, type: "credit" },
          { account_id: expenses.id, amount: 40, type: "credit" }
        ]

        service = described_class.new(date: Date.current, entries: entries)
        result = service.call

        # This should fail because 100 debit != 60 + 40 credits... wait no 60+40=100
        # Actually expenses credit would be unusual but mathematically valid
        expect(result[:success]).to be true
        expect(result[:journal][:entries].length).to eq(3)
      end

      it "handles split transactions" do
        bank = Ledger::Account.create!(name: "Bank", account_type: "asset")
        entries = [
          { account_id: cash.id, amount: 50, type: "debit" },
          { account_id: bank.id, amount: 50, type: "debit" },
          { account_id: revenue.id, amount: 100, type: "credit" }
        ]

        service = described_class.new(date: Date.current, entries: entries)
        result = service.call

        expect(result[:success]).to be true
        expect(result[:journal][:entries].length).to eq(3)
      end
    end

    context "with unbalanced entries" do
      it "returns failure when debits exceed credits" do
        entries = [
          { account_id: cash.id, amount: 100, type: "debit" },
          { account_id: revenue.id, amount: 50, type: "credit" }
        ]

        service = described_class.new(date: Date.current, entries: entries)
        result = service.call

        expect(result[:success]).to be false
        expect(result[:errors].first).to match(/Debits.*must equal credits/)
      end

      it "returns failure when credits exceed debits" do
        entries = [
          { account_id: cash.id, amount: 50, type: "debit" },
          { account_id: revenue.id, amount: 100, type: "credit" }
        ]

        service = described_class.new(date: Date.current, entries: entries)
        result = service.call

        expect(result[:success]).to be false
        expect(result[:errors].first).to match(/Debits.*must equal credits/)
      end

      it "does not create journal or entries on failure" do
        entries = [
          { account_id: cash.id, amount: 100, type: "debit" },
          { account_id: revenue.id, amount: 50, type: "credit" }
        ]

        service = described_class.new(date: Date.current, entries: entries)

        expect { service.call }.not_to change(Ledger::Journal, :count)
        expect { service.call }.not_to change(Ledger::Entry, :count)
      end
    end

    context "with invalid entries" do
      it "returns failure when entries are blank" do
        service = described_class.new(date: Date.current, entries: [])
        result = service.call

        expect(result[:success]).to be false
        expect(result[:errors]).to include("Entries are required")
      end

      it "returns failure when entries are nil" do
        service = described_class.new(date: Date.current, entries: nil)
        result = service.call

        expect(result[:success]).to be false
        expect(result[:errors]).to include("Entries are required")
      end

      it "returns failure with only one entry" do
        entries = [{ account_id: cash.id, amount: 100, type: "debit" }]
        service = described_class.new(date: Date.current, entries: entries)
        result = service.call

        expect(result[:success]).to be false
        expect(result[:errors]).to include("At least two entries are required")
      end
    end

    context "with decimal amounts" do
      it "handles decimal precision correctly" do
        entries = [
          { account_id: cash.id, amount: 99.99, type: "debit" },
          { account_id: revenue.id, amount: 99.99, type: "credit" }
        ]

        service = described_class.new(date: Date.current, entries: entries)
        result = service.call

        expect(result[:success]).to be true
        expect(result[:journal][:entries].first[:amount]).to eq("99.99")
      end

      it "handles string amounts" do
        entries = [
          { account_id: cash.id, amount: "100.50", type: "debit" },
          { account_id: revenue.id, amount: "100.50", type: "credit" }
        ]

        service = described_class.new(date: Date.current, entries: entries)
        result = service.call

        expect(result[:success]).to be true
      end
    end
  end
end
