# Receipts

## Sub-features

- One photo or PDF per transaction: `Transaction::Receiptable`, Active Storage's `has_one_attached :receipt`. Files are under `storage/files/`, and Rails' own file addresses (everything under rails/active_storage) are not drawn.
- Taxes page: `#receipts_count` reads `Receipts 6 of 9`, each label adds `2 receipts missing` (on its own line below `@md`), and each row has `Add receipt` or a checked `Receipt` that opens the file in a new tab. The control sits beside the date on a narrow page. Adding shows `Adding…`, and a refusal shows on the row.
- Edit sheet: a `Receipt` row with `Add receipt`, or `Open`, `Replace` and `Remove` (which asks `Remove the receipt from <name>?`). It saves at once and keeps the sheet open with its unsaved fields, unlike `Taxes` and `Category`. A refusal shows under the row and keeps the old receipt.
- Writing: `PATCH` and `DELETE /transactions/:id/receipt` answer with turbo streams that replace the sheet row and, for a labelled transaction, the Taxes row, count and missing line behind it (`transactions/receipts/update.turbo_stream.erb`). Focus stays on the control by id.
- Demo: the sheet row and the Taxes page read `Not available in the demo`, and no row has a control.
- File checks (`Transaction::Receiptable#keep_receipt`): JPEG, PNG, WebP or PDF judged by the first bytes, never the name or the type the browser sends, up to 10 MB and not empty. A refused file reads `Choose a photo or a PDF.` or `That file is over 10 MB.`, stores nothing, and keeps the old receipt. Taking a tax label off keeps the receipt.
- Merges: a receipt outlives the row it was added to. `Same transaction` shares the typed row's file with every bank row that has none (`Transaction::Receiptable#hand_receipt_to`), and it is one file until the last row lets it go. After `Same account` the kept row takes the other copy's receipt when it has none; a row that was deleted and comes back takes the kept copy's receipt. A copy that still holds a file is hidden instead of destroyed, so neither merge deletes a file.
- Deleting: deleting a transaction hides the row and its receipt, and deletes no file. `Transaction.erase` is the only bulk hard delete: it destroys rows that hold a receipt and bulk deletes the rest. `Import#undo` and deleting a user or an expired sandbox use it, so no attachment, record or file stays behind.
- Daily job: `Transaction.purge_unused_receipts`, from `config/recurring.yml` in production, purges stored files that nothing has used for two days.
- Serving: `GET /transactions/:id/receipt` (`Transactions::ReceiptsController`) sends the file itself, inline, with its stored type and `Cache-Control: private, no-store`. Signed out it goes to sign in. Another user's row, a deleted row, a row without a receipt, a file missing from disk, and every address in the demo are 404.

## How to get to it (user POV)

Taxes in the sidebar, then open a label: `Add receipt` on a row. Or open any transaction's edit sheet, which is also where to replace or remove one.

## Driving it with mp.mjs

- Open the labels first: `mp.mjs js '[...document.querySelectorAll("[data-controller=disclosure] button")].forEach(b => b.click())' --port N`.
- Add on a row: `mp.mjs upload '#row_receipt_control_transaction_N' photo.jpg --port N`, then `mp.mjs wait '#row_receipt_transaction_N a' --text Receipt --port N`.
- Add or replace in the sheet: `mp.mjs upload '#sheet_receipt' file.pdf --port N`. Remove: `mp.mjs click 'dialog[open] button[aria-label="Remove receipt"]' --port N`; the confirm is logged in `tmp/verify/N/dialogs.log`.
- A file to refuse: any text file, whatever its name. A file over 10 MB needs a real PDF or photo header.
- Which rows hold which file: `mp.mjs query 'ActiveStorage::Attachment.pluck(:record_id, :blob_id)'`.
- Stored files: `find storage/files -type f`.
