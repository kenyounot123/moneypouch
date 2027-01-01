# Import

## Sub-features

What a user sees and what to select. The rules behind it live in code: reading files and guessing columns in `app/models/import/sheet.rb` and `app/models/import/columns.rb`, category choices in `app/models/import/category_word.rb`, the preview's sums in `app/models/import/tally.rb`, what counts as already here in `app/models/transaction/importable.rb`.

- Sidebar: `Import` (`/imports/new`), last in the top group, current on every `/imports` path.
- Trail: `nav[aria-label=Breadcrumb]` above the `h1` on both steps, `Import` > `Columns` > `Categories`. There is no Cancel: the `Import` crumb is the way out, and the draft stays until the next upload replaces it.
- Import page, `/imports/new`: the drop zone, `What works`, and only the latest finished import, `Imported 11 transactions from personal.csv on Oct 15.` with `Undo`.
- Drop zone: a `label` with the real `input[type=file]` stretched over it at zero opacity, so a dropped file lands on the input and uploads on `change`. While busy the title reads `Reading the file…`. A file it can't read turns the border to danger and puts the reason in place of the hint, and the draft in progress stays. `.xls`, `.numbers`, and `.ods` can be picked and get `Save it as .xlsx or CSV first.`
- Columns step, `/imports/:id/columns/edit`: the file name and row count (`7 rows from 2 tabs` for a workbook, plus any skipped tab), then `What's in each column?` over a scrolling table with one select per column (`#import_column_<n>`, `aria-label="<header> column"`), the header row, the first 8 rows, and `N more rows`. A select on Skip turns dashed and tertiary as soon as it is picked. After a save, date and amount columns read in mono, amounts align right, and skipped columns read tertiary.
- `Positive amounts are` with `Spent | Income` radios, preselected with the guess. The band hides while any select is on `Spent or income`.
- Field list under the table: `Needed` and `If your file has them`, one `li[data-kind]` per field with a status circle and `Your <header> column` or `No column in your file`. It follows every select with no round trip (`columns_controller.js`). One column when narrow, two from `@md`, three from `@3xl`.
- `Next: categories ↵`: columns that can't be read stay on the step with the messages in the footer's `[role=alert]`. Under 512px of the card (`@lg`) the `Positive amounts are` band and the footer stack at full width.
- Categories step, `/imports/:id/categories/edit`: one row per category word on the rows being added, unmatched first, with its row count and a select (`aria-label="What <word> becomes"`): `New category`, the user's categories, `No category`. A word on a spending category that has money in gets a second line, `└ 16 are money in`, with its own select (`aria-label="What <word> money in becomes"`): the income categories, then `Refund to <category>`, which follows the first select. Matched words with no second line, still on the category they matched, fold into `button[aria-controls=matched_categories]` with `Show` and `Hide`.
- Each category select submits on change. The page morphs, so the scroll position stays and an opened panel stays open.
- Preview under the selects, in the file's own sign, so `personal.csv` reads spending positive and its refund `−$5.50`. Each part shows only when it has rows, and lists show 20 rows, then `And N more.`:
  - `section[aria-label=New]`: the count and sum, then a `└` line per kind (`7 spent`, `1 refund`, `3 income`, `1 transfer`, `1 excluded`).
  - `Already here`: `2 rows, skipped`, then `Row 5 · Oct 2, 2024 · Whole Foods · typed in`, where the source is `typed in`, `from your bank`, `from <filename>`, or `deleted before`.
  - `Can't read`: `1 row, left out`, then `Row 12 · Cinema · Can't read the amount “abc”`.
  - `Total`: every readable row. When the file has its own Total row, `Matches the Total row in personal.csv` or, in danger, `The Total row in personal.csv says $4,183.06`.
  - At 390px names truncate and amounts never wrap.
- Footer: `You can undo the whole import later.` and `Import 11 ↵`. With nothing to add the button is disabled as `Import 0 ↵` and the note says why.
- After Import: `/transactions` on the newest month the file added to, with a toast `Imported 11 transactions from personal.csv` and `Undo`, 24px from the bottom and centered on `main`. The text wraps instead of truncating. Back into a step of a finished import lands on the Import page.
- Undo asks `Remove the 11 transactions from personal.csv?`, followed by `2 receipts and 5 tax labels are deleted with them.` when the kept rows it will remove have any (`Import#receipts_lost_to_undo`, `Import#tax_labels_lost_to_undo`). It removes the rows with their receipt files and the categories only the import created, and lands on the Import page. A row a bank sync has matched since stays, with its category.
- A row the bank already added under another name or day does come in, and the review page offers it as a possible duplicate, see [bank-sync.md](bank-sync.md). The ways into Import from an empty Overview are in [overview.md](overview.md).

## How to get to it (user POV)

Sidebar, Import. Or, as a new user, `Import a file` in Get started on the Overview, or under the composer on the first transaction page.

## Driving it with mp.mjs

- `mp.mjs goto /imports/new --port N`, then `mp.mjs upload 'input[type=file]' test/fixtures/files/imports/personal.csv --port N` prints `/imports/<id>/columns/edit`. `mp.mjs drop 'main form label' <file> --port N` does the same by drag and drop.
- A bad file: write any `.pdf` to a scratch folder and upload it, then `mp.mjs wait 'label .text-danger' --port N` prints the reason.
- Change a column with typeahead, the way a keyboard user does: `mp.mjs type '#import_column_4' 'Sk' --port N` picks Skip. `Next`: `mp.mjs click 'main form[action$="/columns"] button' --port N` (the palette's Add button also matches `form button.bg-action` and comes first), then `mp.mjs wait main --text 'Check what comes in' --port N`.
- Change a category the same way: `mp.mjs type 'select[aria-label="What Coffee becomes"]' 'No' --port N` picks No category and submits. Read the preview with `mp.mjs js 'document.querySelector("section[aria-label=New]").innerText' --port N` (`Already here`, `Can't read` and `Total` the same way). A word with money in has a second select: `mp.mjs type 'select[aria-label="What Coffee money in becomes"]' 'In' --port N` picks `Income` and submits, and the preview moves the row from `refund` to `income` under `New`.
- `mp.mjs click 'button[aria-controls=matched_categories]' --port N` opens the matched categories. It stays open after a category change.
- Import: `mp.mjs click 'main form[action$="/transactions"] button' --port N` (the palette's composer form also posts to `/transactions` and comes first in the page), then `mp.mjs wait '[data-controller=toast]' --port N`.
- Undo: `: > tmp/verify/N/dialogs.log`, `mp.mjs click 'main form[data-turbo-confirm] button' --port N`, then read the confirm text in `tmp/verify/N/dialogs.log`. Leave a step: `mp.mjs click 'nav[aria-label=Breadcrumb] a[href="/imports/new"]' --port N`.
- A newer copy: copy `test/fixtures/files/imports/personal.csv` to a scratch folder, append a row such as `2024-10-11,Blue Bottle,Coffee,5.50,,`, and upload it after importing the original. `New` reads `1 row` and `Already here` `11 rows, skipped`, and the Total line says `The Total row in personal.csv says $4,186.06`, since the new row came after it.
- Same account: write the demo user's download with `mp.mjs query 'File.write("<scratch>/download.csv", User.find_by!(username: "demo").transactions.to_csv)'` and upload it. `New` is gone and `Already here` reads `<count> rows, skipped`. Shift its dates to a year with no rows (`sed -E 's/^20[0-9]{2}-/2020-/'`) for a file whose rows are all new, transfers included.
- Already here, every source: give the demo user a typed-in `Whole Foods` on 2024-10-02 for −$1,234.56 and a bank-backed `Rent` on 2024-10-06 for −$2,000.00 (a `BankTransaction` for any `BankAccount` with `transaction_id` of the transaction, see bank-sync.md), then upload `personal.csv`. Delete both afterwards.
- Proof: `mp.mjs query 'u = User.find_by!(username: "demo"); [u.transactions.count, u.imports.pluck(:id, :filename, :completed_at)]'`.

## Gotchas

- `type` on a closed select works by typeahead, not by the option list: it picks the next option starting with the typed letters and fires `change`. Two letters are safer than one (`Sk` for Skip, since `S` alone may land on Spent or income).
- The upload POSTs a real multipart form, so the server log shows the 422 for a bad file. A draft left behind by a drive stays in the dev database until the next upload replaces it.
- `Import#undo` deletes rows rather than discarding them, so a drive that imports into `demo` and Undoes leaves the user as it was. A drive that stops after Import leaves the rows; Undo them from the Import page.
- `Import::Sheet` reads the file once on upload and stores it as JSON on the draft, so a step never re-reads the file. Editing the fixture does not change a draft; upload again.
- The empty Overview needs a user with no kept transactions, and for By hand, From a file, and From your bank to show in Recent, the Get started list hidden (`mp.mjs click '#get_started button'`). Create one through `/account/new` and Skip for now, and delete it with `bin/rails runner` when done.
