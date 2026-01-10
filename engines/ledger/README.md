# Ledger Engine

A double-entry bookkeeping engine for the CentsAndSensibility personal finance application.

## Overview

The Ledger engine provides a complete double-entry accounting system with:

- **Accounts** - Named buckets with types (asset, liability, equity, income, expense)
- **Journals** - Transaction records containing balanced entries
- **Entries** - Individual debit/credit line items within journals

All functionality is exposed through the `Ledger::API` facade. Other engines should only interact with Ledger through this public API.

## Installation

The engine is automatically loaded when added to the host application's Gemfile:

```ruby
gem "ledger", path: "engines/ledger"
```

Run migrations:

```bash
bin/rails ledger:install:migrations
bin/rails db:migrate
```

## Public API

All methods are called on `Ledger::API` and return Hash responses.

---

### Accounts

#### `create_account`

Creates a new account.

```ruby
Ledger::API.create_account(
  name:,          # String, required - unique account name
  type:,          # String, required - account type (see below)
  currency: "USD" # String, optional - ISO currency code
)
```

**Account Types:**

| Type | Normal Balance | Description |
|------|----------------|-------------|
| `asset` | Debit | Cash, bank accounts, receivables |
| `liability` | Credit | Loans, credit cards, payables |
| `equity` | Credit | Owner's equity, retained earnings |
| `income` | Credit | Salary, revenue, interest income |
| `expense` | Debit | Rent, utilities, groceries |

**Returns:**

```ruby
# Success
{
  success: true,
  account: {
    id: 1,
    name: "Cash",
    type: "asset",
    currency: "USD",
    active: true
  }
}

# Failure
{
  success: false,
  errors: ["Name has already been taken"]
}
```

**Example:**

```ruby
Ledger::API.create_account(name: "Checking Account", type: "asset")
Ledger::API.create_account(name: "Credit Card", type: "liability")
Ledger::API.create_account(name: "Salary", type: "income")
Ledger::API.create_account(name: "Groceries", type: "expense")
```

---

#### `list_accounts`

Lists accounts with optional filtering.

```ruby
Ledger::API.list_accounts(
  type: nil,     # String, optional - filter by account type
  active: true   # Boolean, optional - filter by active status
)
```

**Returns:**

```ruby
{
  accounts: [
    {
      id: 1,
      name: "Cash",
      type: "asset",
      currency: "USD",
      active: true,
      balance: 1500.00
    },
    # ...
  ]
}
```

**Example:**

```ruby
# All active accounts
Ledger::API.list_accounts

# Only asset accounts
Ledger::API.list_accounts(type: "asset")

# Include inactive accounts
Ledger::API.list_accounts(active: false)
```

---

#### `find_account`

Retrieves a single account by ID.

```ruby
Ledger::API.find_account(id) # Integer, required
```

**Returns:**

```ruby
# Found
{
  account: {
    id: 1,
    name: "Cash",
    type: "asset",
    currency: "USD",
    active: true,
    balance: 1500.00
  }
}

# Not found
{ error: "not_found" }
```

---

#### `account_balance`

Gets the balance for an account as of a specific date.

```ruby
Ledger::API.account_balance(
  id,                    # Integer, required - account ID
  as_of: Date.current    # Date, optional - calculate balance as of this date
)
```

**Returns:**

```ruby
{
  balance: 1500.00,
  as_of: #<Date: 2026-01-10>
}

# Not found
{ error: "not_found" }
```

**Balance Calculation:**

- **Debit-normal accounts** (asset, expense): `debits - credits`
- **Credit-normal accounts** (liability, equity, income): `credits - debits`

**Example:**

```ruby
# Current balance
Ledger::API.account_balance(1)

# Balance as of end of last month
Ledger::API.account_balance(1, as_of: Date.current.last_month.end_of_month)
```

---

### Journals

#### `create_journal`

Creates a new journal with balanced entries.

```ruby
Ledger::API.create_journal(
  date:,       # Date, required - transaction date
  entries:,    # Array, required - array of entry hashes (see below)
  memo: nil    # String, optional - transaction description
)
```

**Entry Hash Structure:**

```ruby
{
  account_id: 1,      # Integer, required - account ID
  amount: 100.00,     # Numeric, required - positive amount
  type: "debit"       # String, required - "debit" or "credit"
}
```

**Validation Rules:**

- At least 2 entries required
- Sum of debits must equal sum of credits
- All amounts must be positive

**Returns:**

```ruby
# Success
{
  success: true,
  journal: {
    id: 1,
    date: #<Date: 2026-01-10>,
    memo: "Paycheck deposit",
    entries: [
      { id: 1, account_id: 1, amount: "2000.00", type: "debit" },
      { id: 2, account_id: 2, amount: "2000.00", type: "credit" }
    ]
  }
}

# Failure
{
  success: false,
  errors: ["Debits (100.0) must equal credits (50.0)"]
}
```

**Examples:**

```ruby
# Simple transaction: receive income
Ledger::API.create_journal(
  date: Date.current,
  memo: "Paycheck",
  entries: [
    { account_id: cash_id, amount: 2000, type: "debit" },
    { account_id: salary_id, amount: 2000, type: "credit" }
  ]
)

# Pay expense
Ledger::API.create_journal(
  date: Date.current,
  memo: "Electric bill",
  entries: [
    { account_id: utilities_id, amount: 150, type: "debit" },
    { account_id: cash_id, amount: 150, type: "credit" }
  ]
)

# Split transaction: pay with cash and credit card
Ledger::API.create_journal(
  date: Date.current,
  memo: "Grocery shopping",
  entries: [
    { account_id: groceries_id, amount: 200, type: "debit" },
    { account_id: cash_id, amount: 50, type: "credit" },
    { account_id: credit_card_id, amount: 150, type: "credit" }
  ]
)
```

---

#### `list_journals`

Lists journals with optional filtering.

```ruby
Ledger::API.list_journals(
  from: nil,         # Date, optional - start date filter
  to: nil,           # Date, optional - end date filter
  account_id: nil,   # Integer, optional - filter by account
  limit: 50          # Integer, optional - max results
)
```

**Returns:**

```ruby
{
  journals: [
    {
      id: 1,
      date: #<Date: 2026-01-10>,
      memo: "Paycheck",
      entries: [
        { id: 1, account_id: 1, amount: "2000.00", type: "debit" },
        { id: 2, account_id: 2, amount: "2000.00", type: "credit" }
      ]
    },
    # ...
  ]
}
```

Journals are returned in reverse chronological order (newest first).

**Example:**

```ruby
# Recent transactions
Ledger::API.list_journals(limit: 10)

# Transactions in January
Ledger::API.list_journals(
  from: Date.new(2026, 1, 1),
  to: Date.new(2026, 1, 31)
)

# Transactions affecting a specific account
Ledger::API.list_journals(account_id: cash_id)
```

---

#### `find_journal`

Retrieves a single journal by ID.

```ruby
Ledger::API.find_journal(id) # Integer, required
```

**Returns:**

```ruby
# Found
{
  journal: {
    id: 1,
    date: #<Date: 2026-01-10>,
    memo: "Paycheck",
    entries: [
      { id: 1, account_id: 1, amount: "2000.00", type: "debit" },
      { id: 2, account_id: 2, amount: "2000.00", type: "credit" }
    ]
  }
}

# Not found
{ error: "not_found" }
```

---

### Reports

#### `trial_balance`

Generates a trial balance report showing all account balances.

```ruby
Ledger::API.trial_balance(
  as_of: Date.current  # Date, optional - report as of this date
)
```

**Returns:**

```ruby
{
  accounts: [
    { id: 1, name: "Cash", type: "asset", debit: 1500.00, credit: 0 },
    { id: 2, name: "Credit Card", type: "liability", debit: 0, credit: 500.00 },
    { id: 3, name: "Salary", type: "income", debit: 0, credit: 3000.00 },
    { id: 4, name: "Rent", type: "expense", debit: 1200.00, credit: 0 },
    # ...
  ],
  totals: {
    debit: 2700.00,
    credit: 2700.00   # Should always equal debits
  },
  as_of: #<Date: 2026-01-10>,
  balanced: true       # Indicates if debits == credits
}
```

**Example:**

```ruby
# Current trial balance
report = Ledger::API.trial_balance

# End of year trial balance
report = Ledger::API.trial_balance(as_of: Date.new(2025, 12, 31))

# Verify the books are balanced
if report[:balanced]
  puts "Books are balanced!"
else
  puts "WARNING: Books are not balanced!"
end
```

---

## Double-Entry Bookkeeping Primer

Every financial transaction affects at least two accounts. The fundamental rule:

> **Total Debits = Total Credits**

### The Accounting Equation

```
Assets = Liabilities + Equity + (Income - Expenses)
```

### Debit and Credit Effects

| Account Type | Debit | Credit |
|--------------|-------|--------|
| Asset | Increase | Decrease |
| Liability | Decrease | Increase |
| Equity | Decrease | Increase |
| Income | Decrease | Increase |
| Expense | Increase | Decrease |

### Common Transaction Patterns

**Receive income (e.g., paycheck):**
```ruby
# Cash increases (debit), Income increases (credit)
entries: [
  { account_id: cash, amount: 1000, type: "debit" },
  { account_id: salary, amount: 1000, type: "credit" }
]
```

**Pay an expense (e.g., rent):**
```ruby
# Expense increases (debit), Cash decreases (credit)
entries: [
  { account_id: rent, amount: 500, type: "debit" },
  { account_id: cash, amount: 500, type: "credit" }
]
```

**Transfer between accounts:**
```ruby
# Checking decreases (credit), Savings increases (debit)
entries: [
  { account_id: savings, amount: 200, type: "debit" },
  { account_id: checking, amount: 200, type: "credit" }
]
```

**Pay off credit card:**
```ruby
# Liability decreases (debit), Cash decreases (credit)
entries: [
  { account_id: credit_card, amount: 300, type: "debit" },
  { account_id: cash, amount: 300, type: "credit" }
]
```

---

## Error Handling

All API methods return hashes. Check for errors:

```ruby
result = Ledger::API.create_account(name: "", type: "asset")

if result[:success]
  account = result[:account]
  puts "Created account #{account[:id]}"
else
  puts "Errors: #{result[:errors].join(', ')}"
end

# For find operations
result = Ledger::API.find_account(999)

if result[:error]
  puts "Account not found"
else
  account = result[:account]
end
```

---

## Testing

Run the engine specs:

```bash
bundle exec rspec engines/ledger/spec
```

---

## Architecture

```
engines/ledger/
├── app/
│   ├── models/ledger/
│   │   ├── account.rb
│   │   ├── journal.rb
│   │   └── entry.rb
│   └── services/ledger/
│       ├── create_account.rb
│       ├── create_journal.rb
│       ├── account_balance.rb
│       └── trial_balance.rb
├── lib/ledger/
│   ├── api.rb              # Public facade (use this!)
│   ├── engine.rb
│   └── version.rb
└── spec/
```

**Important:** Always use `Ledger::API` methods. Do not access models or services directly from other engines.

## License

The gem is available as open source under the terms of the [MIT License](https://opensource.org/licenses/MIT).
