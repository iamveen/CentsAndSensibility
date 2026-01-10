# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

CentsAndSensibility is a personal finance Rails 8 application using a modular engine-based architecture. All business logic resides in Rails engines under `engines/`, with the host app serving primarily as a mounting point.

## Commands

```bash
# Install dependencies
bundle install

# Database
bin/rails db:migrate
bin/rails ledger:install:migrations  # Copy engine migrations to host

# Run all tests
bundle exec rspec

# Run engine-specific tests
bundle exec rspec engines/ledger/spec

# Run a single test file
bundle exec rspec engines/ledger/spec/models/ledger/account_spec.rb

# Run a single test by line number
bundle exec rspec engines/ledger/spec/models/ledger/account_spec.rb:25

# Linting
bin/rubocop

# Rails console
bin/rails console
```

## Architecture

### Engine-Based Design

All functionality lives in mountable Rails engines under `engines/`:

- **core** - Shared base classes and utilities (minimal currently)
- **ledger** - Double-entry bookkeeping system (accounts, journals, entries)

### Key Architectural Rules

1. **Engines expose public APIs via Facade classes** - Each engine has a `ModuleName::API` class (e.g., `Ledger::API`) that serves as the only public interface
2. **Engines communicate only through APIs** - Never access another engine's models or services directly
3. **No cross-engine table joins** - Engines must remain database-independent from each other
4. **Engine dependencies declared in gemspec** - The ledger engine depends on core

### Ledger Engine Structure

```
engines/ledger/
├── app/models/ledger/      # Account, Journal, Entry
├── app/services/ledger/    # CreateAccount, CreateJournal, AccountBalance, TrialBalance
├── lib/ledger/api.rb       # Public facade - USE THIS
└── spec/                   # Engine specs
```

### Double-Entry Bookkeeping

The Ledger engine implements standard double-entry accounting:
- **Account types**: asset, liability, equity, income, expense
- **Journals** must balance (sum of debits = sum of credits)
- **Entries** are always positive amounts with a type (debit/credit)

Example API usage:
```ruby
Ledger::API.create_account(name: "Cash", type: "asset")
Ledger::API.create_journal(
  date: Date.current,
  memo: "Deposit",
  entries: [
    { account_id: 1, amount: 100, type: "debit" },
    { account_id: 2, amount: 100, type: "credit" }
  ]
)
Ledger::API.trial_balance
```

## Adding New Engines

When creating a new engine:
1. Generate with: `rails plugin new engines/engine_name --mountable --skip-test`
2. Add `spec.add_dependency "core"` to gemspec if needed
3. Create `lib/engine_name/api.rb` as the public facade
4. Mount in `config/routes.rb`
5. Add to host `Gemfile`: `gem "engine_name", path: "engines/engine_name"`
