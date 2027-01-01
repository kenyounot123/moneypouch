# Tax labels

## Sub-features

- A transaction has one of three tax answers, apart from its category: a label, `Not for taxes`, or not answered. `Transaction::Taxable` holds it in `transactions.tax_label_id` and `transactions.left_out_of_taxes`, and the database refuses both at once. Neither changes a category or any total.
- Every account starts with `Donations`, `Medical`, and `Side work`, sandboxes too. A label is a `TaxLabel`; two cannot differ only by case, spaces, or punctuation, and a name needs a letter or a number.
- Row menu: on `/transactions` and a category's page, hovering or focusing a row from `@xl` shows `button[aria-label=Taxes]` in the actions. One popover per page, `#tax_menu` (`transactions/_tax_menu.html.erb`), moves next to the button that opened it. It lists the labels with a check on the current one, `Not for taxes`, and `Edit labels`, and scrolls inside itself past `min(20rem,45dvh)`. Choosing the checked entry again clears the answer. The pick sends `PATCH /transactions/:id/tax_answer` (blank id means `Not for taxes`) or `DELETE /transactions/:id/tax_answer`, both `Transactions::TaxAnswersController`. Another user's label or row is 404.
- Keys: Enter on the folder button opens the menu with the current choice focused, Up and Down move and wrap, Enter saves, Escape closes and returns to the button. Left and Right do not step the month while it is open. A page refresh closes it. A pick by mouse or touch leaves focus off the row, so the tag shows once the pointer leaves; a pick by key returns focus to the folder.
- Tag: a labelled row reads `Taxes: <label>`, after the name from `@xl` and in the second line below that. From `@xl` the tag and `Excluded` step aside while the row's actions show, and a long label is cut short. In a tight row the note gives way first, then the tag down to `Taxe…`, and the name last.
- Sheet: the `Taxes` field (`#sheet_taxes`) lists `Not answered`, each label, and `Not for taxes`. A change saves at once and closes the sheet, as a category does. This is the only way to answer below `@xl`.
- Adding: `!word` in the composer labels the new row, see [voucher.md](voucher.md) for how the word is read and [composer.md](composer.md) for its list, preview, and color.
- Settings: the `Tax labels` section (`#tax_labels`) renames each label and adds one (`POST /tax_labels`, `PATCH /tax_labels/:id`, `TaxLabelsController`). A taken name reads `<name> is already a tax label.` in `#alert` and changes nothing. Rename and Add keep the page where it is, also after arriving through `#tax_labels`. There is no delete.
- Search: `!word` in the Transactions search finds the label `TaxLabel.closest_to` picks: the exact name, else the only label that starts with the word, ignoring case, spaces, and punctuation. The token reads `Taxes: <label>`, several labels mean any of them, and it narrows with every other token. An unknown word carries `No tax label matches “word”.` The popup offers the labels after `!` and for a word that starts one, and Help's search topic lists `!medical`.
- Merges: `Same transaction` and `Same account` carry the answer to the row that stays. A label beats `Not for taxes`, which beats not answered, and two labels keep the staying row's. A deleted row brought back from a kept copy takes that copy's answer.

## How to get to it (user POV)

Type `!medical` while adding. Or Transactions in the sidebar, then the folder on a row, or tap a row on a phone. Settings holds the labels, and `Edit labels` in the row menu goes there.

## Driving it with mp.mjs

- Menu: `$M hover '#transaction_N div.transaction-row' --port N`, then `$M click '#transaction_N div.transaction-row button[aria-label=Taxes]' --port N`, then `$M wait '#tax_menu:popover-open' --port N`. Click a choice with `'#tax_menu button[data-tax-answer-target=choice]:nth-of-type(2)'`; `Not for taxes` is the last one.
- Read the answer with `$M query 'Transaction.find(N).then { |t| [ t.tax_label&.name, t.left_out_of_taxes ] }'`.
- Sheet: at 375 wide, click the row's `a[data-turbo-frame=sheet]`, wait for `select#sheet_taxes`, focus it with `js`, and press `ArrowDown`.
- A live refresh without a second tab: `$M js 'Turbo.renderStreamMessage("<turbo-stream action=refresh></turbo-stream>")' --port N`.

## Gotchas

- The row's actions are `display: none` without hover or focus, and `:focus-within` does not reach the row from inside an open popover. `has-[:popover-open]` on the actions group is what keeps the menu drawn when the pointer is elsewhere.
- Adding the column with `add_reference` or `add_check_constraint` would rebuild `transactions` and delete every `duplicate_answers` row. `test/lint/migrations_test.rb` holds later migrations to `disable_ddl_transaction!`.
