# Taxes

## Sub-features

- `GET /taxes` (`TaxesController#index`) redirects to last year from January through April, else this year (`TaxFolder.default_year`, in the browser's time zone). `GET /taxes/2026` shows one year. A future year, or anything but four digits, is 404.
- `<h1>` `2026 taxes`, `Everything you'll want in one place when you file.`, and `nav[aria-label=Year]` with `‹ 2025`, the shown year, and `2027 ›` up to this year.
- `Get my tax folder` beside the years opens `dialog#tax_folder_download`: `Your 2026 tax folder`, Summary, Transactions (`8 rows in a spreadsheet`) and Receipts (`6 files, named by date and place`), `3 receipts missing. You can download now and again later.` when any are, `Cancel`, and `Download`. The demo leaves out Receipts. With nothing labelled the button is disabled. The dialog stays open through a live refresh, and its counts change when a receipt is added.
- `Download` is `GET /taxes/2026/download` (`Taxes::DownloadsController#show`), which sends `moneypouch-taxes-2026.zip` from `TaxFolder#zip` (`TaxFolder::Archive`) and deletes its temporary file once sent.
- In the zip: Summary.csv (one row per label, then `Total`), Transactions.csv (by label, then date), and `Receipts/<label>/<date> <name> <amount>.<ending>`. Both CSV files start with a UTF-8 byte order mark and put `'` before text a spreadsheet would run. A receipt gone from disk reads `File missing` in its cell. Summary.csv counts receipts the way the page does, so it still counts that one.
- Total: `In your folder` over `[data-field=total]` (money out), `$4,320.00 came in` beside it (`[data-field=money-in]`, only with money in), `8 transactions`, and `Receipts 6 of 8`. Every kept labelled transaction dated in the year counts, transfers and excluded ones too (`TaxFolder#groups`). Money in is never taken off money out.
- With nothing labelled that year the total gives way to `Nothing is labelled for 2026 yet.`, how to label, `Go to Transactions`, and `Edit labels`.
- Under it, when true, the check-in's late bank account line and possible duplicate link for the year's latest finished month (`TaxFolder#latest_finished_month`). The demo shows no duplicate link.
- `#might-belong-heading` Might belong here, hidden when empty: ten suggestions, newest first, then `19 more after these`. Each has `Add to <label>` and `No`, both `PATCH /transactions/:id/tax_answer`. A toast reads `Red Cross added to Donations` or `Red Cross left out of taxes` with `Undo` (`DELETE` on the same address). The toast comes only from a first answer, so a change to an already answered row offers none.
- Suggestions (`TaxFolder#suggestions`, `TaxFolder::PastAnswers`) are for kept, non-transfer rows with no tax answer. The newest answer for the same name (any year, case ignored) decides, and a No suggests nothing. A name never answered takes its category's most used label, once two rows there have that label and labels outnumber Nos. Income categories suggest nothing.
- `#labels-heading` Labels, with `Edit labels` to `/settings#tax_labels`: one `#folder_tax_label_N` per label with its count, `came in`, and money out. A label with rows is a button that opens them (`disclosure_controller.js`, kept open through a refresh). Each row has name, date, an `Excluded` tag when true, its receipt control (see [receipts.md](receipts.md)), and amount; an `a[data-turbo-frame=sheet]` named for the row covers it and opens the edit sheet (see [transactions.md](transactions.md)).
- Foot: `MoneyPouch keeps your records together. It doesn't decide what you can deduct or work out what you owe.`
- The page streams from `[user, :transactions]`.

## How to get to it (user POV)

Taxes in the sidebar, under Trends. From a wrapped-up check-in, `See your tax folder`.

## Driving it with mp.mjs

- `mp.mjs goto /taxes/2026 --port N`, then `mp.mjs wait 'main h1' --text 'taxes' --port N`.
- Suggestions need one labelled row first. Label with the row's folder button, or `bin/rails runner 'u = User.find_by!(username: "demo"); u.transactions.where(name: "CVS").latest.first.label_for_taxes(u.tax_labels.find_by!(name: "Medical"))'`.
- Answer the first: `mp.mjs click 'section[aria-labelledby=might-belong-heading] li:nth-child(1) form:first-of-type button' --port N`, then `mp.mjs wait '[data-controller=toast]' --port N`. `mp.mjs click '[data-controller=toast] button' --port N` undoes it.
- Download: headless Chrome keeps no file, so fetch the link: `mp.mjs js 'fetch("/taxes/2026/download").then(r => r.blob()).then(b => new Promise(done => { const f = new FileReader(); f.onload = () => done(f.result.split(",")[1]); f.readAsDataURL(b) }))' --port N`, then decode the base64 and `unzip -l` it.
- The development cable adapter is `async`, so a broadcast from `bin/rails runner` never reaches the page. Force the live refresh with `mp.mjs js 'Turbo.session.refresh(location.href)' --port N`.
- Open a label: `mp.mjs click '#folder_tax_label_N button' --port N`; then click `'#transaction_N > a'` and wait for `'dialog[open] h2'`.
- December counts as finished for the notices and the check-in only once the browser's date is in the next month: `mp.mjs zone Pacific/Kiritimati --port N`, then load a page twice.

## Gotchas

- A No on the newest row of a name removes every suggestion for that name, so answering one row can take several off the list.
