# frozen_string_literal: true

module Ledger
  class CreateJournal
    def initialize(date:, entries:, memo: nil)
      @date = date
      @memo = memo
      @entries_data = entries
    end

    def call
      return validation_error("Entries are required") if @entries_data.blank?
      return validation_error("At least two entries are required") if @entries_data.length < 2

      debits = @entries_data.select { |e| e[:type] == "debit" }.sum { |e| BigDecimal(e[:amount].to_s) }
      credits = @entries_data.select { |e| e[:type] == "credit" }.sum { |e| BigDecimal(e[:amount].to_s) }

      return validation_error("Debits (#{debits}) must equal credits (#{credits})") if debits != credits

      journal = Journal.new(date: @date, memo: @memo)

      @entries_data.each do |entry_data|
        journal.entries.build(
          account_id: entry_data[:account_id],
          amount: entry_data[:amount],
          entry_type: entry_data[:type]
        )
      end

      if journal.save
        {
          success: true,
          journal: serialize_journal(journal)
        }
      else
        {
          success: false,
          errors: journal.errors.full_messages
        }
      end
    end

    private

    def validation_error(message)
      { success: false, errors: [message] }
    end

    def serialize_journal(journal)
      {
        id: journal.id,
        date: journal.date,
        memo: journal.memo,
        entries: journal.entries.map { |e| serialize_entry(e) }
      }
    end

    def serialize_entry(entry)
      {
        id: entry.id,
        account_id: entry.account_id,
        amount: entry.amount.to_s,
        type: entry.entry_type
      }
    end
  end
end
