# Rules

## Sub-features

- `GET /rules` (`RulesController#index`), titled `Rules`: the `h1`, `A rule gives transactions from your bank a category for you, so you only pick it once.`, then `How a rule works` (`rules/_explainer`) with `Looks at the name`, `Fills in the category`, and `Leaves the rest alone`, side by side from `@2xl` of `main`'s width and stacked below. The page is capped at `max-w-3xl`. It is the only full list of rules. How one is made, and what it does to new transactions, is in [bank-sync.md](bank-sync.md).
- `Your rules` with the count, then one `li#rule_<id>` per rule (`rules/_rule`), by name ignoring case (`Rule.alphabetically`): `“<name>”`, an arrow, the category button, `N with this name` (kept transactions from the bank with that name, on every account), and `Forget`. From `@2xl` they line up in the `rule-columns` grid under `When the name is`, `Put it in`, and `From your bank`. Below it the name has its own line, then the arrow and button, then the count with `Forget` at the right edge. A rule changed in the last minute has the soft highlight and `data-just-made`.
- Editing: the category button is a bordered field, `Transfer` with its icon for a transfer rule, named `<category>, category for “<name>”`. It opens the same picker as a transaction row (`category_picker_controller.js`), and a pick is `PATCH /rules/:id` (`RulesController#update`, `Rule#categorize_as`). An unknown name makes the category, an income one when the rule's current category is income. The changed rule fills same-name transactions from the bank that have no category. Ones that already have a category or a transfer keep it, and the next sync uses the new pick. A blank pick changes nothing and shows `A rule needs a category or Transfer. To stop using it, choose Forget.` in `#alert`.
- `Forget` (`DELETE /rules/:id`, `RulesController#destroy`) asks `Forget the rule for “<name>”? Transactions already there keep their category. New ones won't get it.`, deletes the rule, and goes back to the page it came from, else `/rules`.
- With no rules: `No rules yet.`, `Give a transaction from your bank a category, then choose Make a rule.`, and, for a user with no SimpleFIN connection, `Connect your bank` to `/settings`.
- Not in the demo: the three routes answer 404 and the sidebar has no Rules link.

## How to get to it (user POV)

`Rules` in the sidebar, under Categories. Also `Edit rules` in the Rules column of the From your bank page.

## Driving it with mp.mjs

- A rule needs no bank connection to show on the page. Make one with `bin/rails runner 'User.first.rules.create!(name: "Grocery store", name_key: "grocery store", category: User.first.categories.spending.first)'`, and remove it with `Forget` or the runner when done. Its count is `0 with this name` unless the bank added transactions with that name.
- Page: `mp.mjs goto /rules --port N`, `mp.mjs text main --port N`. Read the rules with `mp.mjs query 'User.first.rules.alphabetically.map { [_1.name, _1.category&.name, _1.transfer] }'`.
- Pick: `mp.mjs click 'li[id^=rule_] button[data-action="category-picker#open"]' --port N`, `mp.mjs type 'li[id^=rule_] input[role=combobox]' 'Dining' --port N`, `mp.mjs key Enter --port N`. Type `Transfer` for a transfer.
- Forget: `: > tmp/verify/N/dialogs.log`, `mp.mjs click 'li[id^=rule_] form[data-turbo-confirm] button' --port N`, then read the question in `tmp/verify/N/dialogs.log`.
- Phone: `mp.mjs resize 375 812 --port N`, then `mp.mjs js 'document.documentElement.scrollWidth > document.documentElement.clientWidth' --port N` reads `false`.

## Gotchas

- The picker opens with the current category selected and lists only what starts with it. Type to replace it and see the others.
- A rule's name is the bank's, without trailing reference numbers, and `name_key` also drops case, digits, and punctuation. A rule made with `bin/rails runner` needs a `name_key` in that form (`BankTransaction::Name#key`) to match anything.
