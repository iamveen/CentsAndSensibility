# frozen_string_literal: true

module Ledger
  class CreateAccount
    def initialize(name:, type:, currency: "USD")
      @name = name
      @type = type
      @currency = currency
    end

    def call
      account = Account.new(
        name: @name,
        account_type: @type,
        currency: @currency
      )

      if account.save
        {
          success: true,
          account: serialize_account(account)
        }
      else
        {
          success: false,
          errors: account.errors.full_messages
        }
      end
    end

    private

    def serialize_account(account)
      {
        id: account.id,
        name: account.name,
        type: account.account_type,
        currency: account.currency,
        active: account.active
      }
    end
  end
end
