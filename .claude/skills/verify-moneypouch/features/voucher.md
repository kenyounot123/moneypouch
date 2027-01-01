# Voucher

## Sub-features

- `Transaction::Shorthand.read(shorthand, today:)` reads typed shorthand into a `Transaction::Shorthand::Parts` with `name`, `amount_in_cents`, `category_word`, `tax_label_word`, `occurred_on`, `dated`, `tokens` (the marks the composer colors), and `errors`. It is pure. `dated` is true only when the shorthand names a date, so `coffee 5` is not dated and `coffee 5 today` is.
- `Voucher.new(shorthand, user:, today:, complete: false, calendar: nil)` adds the category and the tax label and never writes. `calendar:` is the date fragment the `@` calendar is following (`GET /voucher?calendar=sep`); `#aim` reads it through `Transaction::Shorthand.aim(fragment, today:)` into an `Aim(on, exact)` the calendar moves its cursor to, and the preview carries it as `data-calendar`. Construction stores its inputs only. `category`, `tax_label`, and `completion` each run their query on first call and memoize the result, nil included. `tax_label` runs none when the line has no `!word`.
  - With `complete: true`, shorthand of 2 or more non-space characters with no digit, `#`, `@`, `$`, `+`, or `!` looks up the user's kept names that start with it (ASCII case-insensitive, LIKE wildcards escaped), ranked by use count then latest `occurred_on`, and takes the first longer than the shorthand. `#completion` is the full completed name in its stored spelling, or nil. The category then comes from the completed name. The lookup is `Transaction.name_starting_with`.
  - A `#word` matches the user's category, ignoring ASCII case. No match gives an unsaved `Category`, an income category when the amount is money in.
  - With no `#word`, the category comes from the user's latest kept transaction with the same name, else, for money in, the user's built-in `Income` category (`User#income_category`). This runs even when the amount is missing, so the preview shows the category while the person is still typing. Shorthand with no name skips the lookup.
- Amounts: `5`, `5.50`, `$5.50`, `.50`, `-5`, `1,650` read as money out. A leading `+` reads as money in. An unsigned amount whose category is an income one, by `#word` or from history, also reads as money in (`Voucher#amount_in_cents`), so `work payment 3491.60 #income` saves `+$3,491.60`; a typed `-` stays money out. `Transaction::Shorthand::Parts#signed` tells a typed sign from a bare amount. A marked amount (`$`, a sign, cents, or a thousands comma) wins over bare numbers, else the last bare number wins.
- Dates: `sep 26`, `sep 1st`, `sep 26 2025`, `9/26`, `9/26/26`, `2026-09-26`, `today`, `yesterday`, and full weekday names, each also with a leading `@` (`@yesterday`, `@9/26`, `@sep 26`). No date means `today`.
- Tax labels: a word that starts with `!` is the tax label, trailing punctuation dropped, so `Yum! 5` is still named `Yum!` and `#!` or `!!` stay in the name. Only the first one is taken. `Voucher#tax_label` is `TaxLabel.closest_to` on the user's labels: the exact name, else the only label that starts with the word, ignoring case, spaces, and punctuation, so `!med`, `!side`, and `!sidework` work. A word that matches none, or fits two, adds `No tax label matches “word”.` after the other errors, and nothing is saved. `!` never makes a label.
- Errors: `Type an amount, like 5.50` and `Type a name, like coffee`. The preview shows them only after Enter answers 422; while typing, `coffee` previews `Uncategorized · Today`.
- A bare `#`, `@`, or `!` is taken out of the name, and a bare `#` leaves the category to inference: `Trader Joe's 64.12 #` reads name `Trader Joe's`. A `#` followed only by punctuation, like `#!`, stays in the name.
- `#attributes`, `#tokens`, `#valid?`, `#money_in?`, `#dated?`, `#completion`, `#category_word`, `#category_name`, `#tax_label`, `#tax_label_word`, `#inferred?`, `#aim`, `#calendar`.

## The preview's two shapes

`vouchers/_voucher.html.erb` renders both and CSS picks one (`in-[dialog]:`), so `GET /voucher` and a 422 carry both. Inside `dialog#palette` it is the status line and the format line, as above. Outside a dialog, on `/first_transaction`, they are hidden and four `[data-reading=name|amount|date|category]` rows show instead, see [onboarding.md](onboarding.md). `VouchersHelper#voucher_name_value`, `#voucher_amount_value`, `#voucher_date_value`, and `#voucher_category_value` read the parts. The row target `[data-composer-target=row]` and its data attributes are the same in both.

## How to get to it (user POV)

A user reaches it through the composer on `/`. Every keystroke renders `GET /voucher?shorthand=...`, see [composer.md](composer.md). The Ruby API is also driven directly through `query`.

## Driving it with mp.mjs

`query` needs no running instance. Pass a fixed `today:` so dates are reproducible.

- Read shorthand:
  `mp.mjs query 'd = Voucher.new("coffee 5.50 yesterday", user: User.find_by!(username: "demo"), today: Date.new(2026, 9, 27)); d.attributes.merge(errors: d.errors, category: d.category_name, inferred: d.inferred?)'`
  prints `name: "coffee", amount_in_cents: -550, occurred_on: Sat, 26 Sep 2026`, `errors: []`.
- Grammar only: `mp.mjs query 'Transaction::Shorthand.read("Forever 21 $40 sep 26 #shopping", today: Date.new(2026, 9, 27)).to_h'` prints `name: "Forever 21", amount_in_cents: -4000, category_word: "shopping"`.
- Inference: run `bin/rails "dev:transactions[100]"` first, then parse a name that exists, such as `"Blue Bottle Mission 4.75"`. `[d.category_name, d.inferred?, d.category.persisted?]` prints `["Food", true, true]`.
- Money in: `"paycheck +2400"` previews `ok · +$2,400.00 · Income · Today`.
- New category: `"lunch 12 #brandnew"` gives `d.category.persisted?` `false`, and `Category.count` is unchanged.
- Tax label: `mp.mjs query 'Voucher.new("CVS 24.10 !med", user: User.find_by!(username: "demo"), today: Date.current).tax_label&.name'` prints `"Medical"`.
- Errors: `"coffee"` gives `["Type an amount, like 5.50"]`. `"5"` gives `["Type a name, like coffee"]`.
- Completion: `mp.mjs query 'Voucher.new("Tra", user: User.find_by!(username: "demo"), today: Date.current, complete: true).then { [_1.completion, _1.category_name] }'` prints `["Trader Joe's", "Groceries"]` when the history holds `Trader Joe's`.
- No writes: `query` opens SQLite read-only, so a parse that wrote would raise `SQLite3::ReadOnlyException`. Also compare `Transaction.count` and `Category.count` before and after.

## Gotchas

- `today:` is required. In a request `Date.current` is the browser's zone from the `time_zone` cookie (UTC when the cookie is missing or unknown). In `query` it is the app zone, UTC, so a lane run near midnight can shift `today` and `yesterday`.
- The `demo` user has no transactions in a fresh database, so inference returns `nil` until `dev:transactions` runs. Its names look like `Blue Bottle` or `Blue Bottle Mission`, not `coffee`.
- A weekday word inside a name reads as a date: `Ruby Tuesday 25` reads `name: "Ruby"`.
- An impossible date such as `feb 30` stays in the name. A typed year outside 20 years back to 1 year ahead is not read as a year: `9/26/1990` stays in the name whole, but `sep 26 1990` reads Sep 26 and leaves `1990` as a bare number, so `coffee 5 sep 26 1990` reads $1,990.00 and `coffee $5 sep 26 1990` reads name `coffee 1990`.
- An amount of zero or over 7 dollar digits stays in the name.
- Shell quoting: wrap the Ruby in single quotes and use double quotes inside. A `$` inside single quotes is safe.
