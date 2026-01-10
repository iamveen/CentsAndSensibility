# frozen_string_literal: true

require "rails_helper"

RSpec.describe Ledger::CreateAccount do
  describe "#call" do
    context "with valid attributes" do
      it "creates an account" do
        service = described_class.new(name: "Cash", type: "asset")

        expect { service.call }.to change(Ledger::Account, :count).by(1)
      end

      it "returns success with account data" do
        service = described_class.new(name: "Cash", type: "asset")
        result = service.call

        expect(result[:success]).to be true
        expect(result[:account][:name]).to eq("Cash")
        expect(result[:account][:type]).to eq("asset")
        expect(result[:account][:currency]).to eq("USD")
        expect(result[:account][:active]).to be true
        expect(result[:account][:id]).to be_present
      end

      it "uses default currency when not specified" do
        service = described_class.new(name: "Cash", type: "asset")
        result = service.call

        expect(result[:account][:currency]).to eq("USD")
      end

      it "accepts custom currency" do
        service = described_class.new(name: "Euro Account", type: "asset", currency: "EUR")
        result = service.call

        expect(result[:account][:currency]).to eq("EUR")
      end

      Ledger::Account::ACCOUNT_TYPES.each do |type|
        it "creates account with type '#{type}'" do
          service = described_class.new(name: "Test #{type}", type: type)
          result = service.call

          expect(result[:success]).to be true
          expect(result[:account][:type]).to eq(type)
        end
      end
    end

    context "with invalid attributes" do
      it "returns failure when name is blank" do
        service = described_class.new(name: "", type: "asset")
        result = service.call

        expect(result[:success]).to be false
        expect(result[:errors]).to include("Name can't be blank")
      end

      it "returns failure when type is invalid" do
        service = described_class.new(name: "Cash", type: "invalid")
        result = service.call

        expect(result[:success]).to be false
        expect(result[:errors]).to include("Account type is not included in the list")
      end

      it "returns failure when name is duplicate" do
        Ledger::Account.create!(name: "Cash", account_type: "asset")
        service = described_class.new(name: "Cash", type: "asset")
        result = service.call

        expect(result[:success]).to be false
        expect(result[:errors]).to include("Name has already been taken")
      end

      it "does not create an account on failure" do
        service = described_class.new(name: "", type: "asset")

        expect { service.call }.not_to change(Ledger::Account, :count)
      end
    end
  end
end
