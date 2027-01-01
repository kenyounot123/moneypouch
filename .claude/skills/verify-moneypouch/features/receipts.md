# Receipts

## Sub-features

- One photo or PDF per transaction: `Transaction::Receiptable`, Active Storage's `has_one_attached :receipt`. Files are under `storage/files/`, and Rails' own file addresses (everything under rails/active_storage) are not drawn.
- File checks (`Transaction::Receiptable#keep_receipt`): JPEG, PNG, WebP or PDF judged by the first bytes, never the name or the type the browser sends, up to 10 MB and not empty. A refused file reads `Choose a photo or a PDF.` or `That file is over 10 MB.`, stores nothing, and keeps the old receipt. Taking a tax label off keeps the receipt.
- Merges: a receipt outlives the row it was added to. `Same transaction` shares the typed row's file with every bank row that has none (`Transaction::Receiptable#hand_receipt_to`), and it is one file until the last row lets it go. After `Same account` the kept row takes the other copy's receipt when it has none; a row that was deleted and comes back takes the kept copy's receipt. A copy that still holds a file is hidden instead of destroyed, so neither merge deletes a file.
- Deleting: deleting a transaction hides the row and its receipt, and deletes no file. `Transaction.erase` is the only bulk hard delete: it destroys rows that hold a receipt and bulk deletes the rest. `Import#undo` and deleting a user or an expired sandbox use it, so no attachment, record or file stays behind.
- Daily job: `Transaction.purge_unused_receipts`, from `config/recurring.yml` in production, purges stored files that nothing has used for two days.
- Serving: `GET /transactions/:id/receipt` (`Transactions::ReceiptsController`) sends the file itself, inline, with its stored type and `Cache-Control: private, no-store`. Signed out it goes to sign in. Another user's row, a deleted row, a row without a receipt, a file missing from disk, and every address in the demo are 404.

## How to get to it (user POV)

A transaction's receipt is added from its row on the Taxes page or from the edit sheet.

## Driving it with mp.mjs

- Which rows hold which file: `mp.mjs query 'ActiveStorage::Attachment.pluck(:record_id, :blob_id)'`.
- Stored files: `find storage/files -type f`.
