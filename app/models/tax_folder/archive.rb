class TaxFolder::Archive
  SUMMARY_HEADINGS = [ "Label", "Transactions", "Money out", "Money in", "Receipts", "Receipts missing" ]
  TRANSACTION_HEADINGS = [ "Date", "Name", "Label", "Money out", "Money in", "Currency", "Category", "Note", "Bank account", "Receipt" ]
  FILE_MISSING = "File missing"
  BYTE_ORDER_MARK = "\uFEFF"
  FORMULA_START = /\A[=+\-@\t\r]/
  UNSAFE_IN_FILE_NAMES = /[\/\\:*?"<>|[:cntrl:]]/
  LONGEST_NAME_IN_BYTES = 60

  def initialize(folder)
    @folder = folder
  end

  def write
    file = Tempfile.new([ "tax-folder-", ".zip" ], binmode: true)

    Zip::OutputStream.open(file.path) do |zip|
      receipt_paths = add_receipts(zip)
      add_csv(zip, "Summary.csv", summary_rows)
      add_csv(zip, "Transactions.csv", transaction_rows(receipt_paths))
    end

    file
  rescue StandardError
    file&.close!
    raise
  end

  private
    def add_receipts(zip)
      directories = Set.new

      @folder.groups.each_with_object({}) do |group, receipt_paths|
        directory = "Receipts/#{unused_name(safe_name(group.tax_label.name), "", directories)}"
        file_names = Set.new

        group.transactions.reverse.select(&:receipt?).each do |transaction|
          receipt_paths[transaction] = add_receipt(zip, transaction, directory, file_names)
        end
      end
    end

    def add_receipt(zip, transaction, directory, file_names)
      if transaction.receipt_stored?
        name = [ transaction.occurred_on.iso8601, safe_name(transaction.name), decimal(transaction.amount_in_cents.abs) ].compact_blank.join(" ")
        path = "#{directory}/#{unused_name(name, transaction.receipt_extension, file_names)}"
        zip.put_next_entry(Zip::Entry.new("", path, compression_method: Zip::Entry::STORED))
        transaction.receipt.download { |chunk| zip.write(chunk) }
        path
      else
        FILE_MISSING
      end
    end

    def safe_name(text)
      text.unicode_normalize(:nfc).gsub(UNSAFE_IN_FILE_NAMES, "-").sub(/\A[. ]+/, "")
        .truncate_bytes(LONGEST_NAME_IN_BYTES, omission: "").sub(/[. ]+\z/, "")
    end

    def unused_name(name, extension, taken)
      candidate = "#{name}#{extension}"
      copy = 1

      until taken.add?(candidate.downcase(:fold))
        copy += 1
        candidate = "#{name} (#{copy})#{extension}"
      end

      candidate
    end

    def summary_rows
      labels = @folder.groups.map do |group|
        [ group.tax_label.name, group.count, decimal(group.spent), decimal(group.money_in), group.receipts_count, group.missing_receipts ]
      end
      total = [ "Total", @folder.count, decimal(@folder.spent), decimal(@folder.money_in), @folder.receipts_count, @folder.missing_receipts ]

      [ SUMMARY_HEADINGS, *labels, total ]
    end

    def transaction_rows(receipt_paths)
      Transaction.preload_bank_accounts(@folder.groups.flat_map(&:transactions))

      rows = @folder.groups.flat_map do |group|
        group.transactions.reverse.map do |transaction|
          transaction_row(transaction, group.tax_label, receipt_paths[transaction])
        end
      end

      [ TRANSACTION_HEADINGS, *rows ]
    end

    def transaction_row(transaction, tax_label, receipt_path)
      if transaction.money_in?
        money_in = decimal(transaction.amount_in_cents)
      else
        money_out = decimal(transaction.cost_in_cents)
      end

      [ transaction.occurred_on.iso8601, transaction.name, tax_label.name, money_out, money_in,
        transaction.currency, transaction.category_name, transaction.note, transaction.bank_account_name, receipt_path ]
    end

    def add_csv(zip, file_name, rows)
      text = CSV.generate do |csv|
        rows.each { |row| csv << row.map { |cell| without_formula(cell) } }
      end

      zip.put_next_entry(file_name)
      zip.write(BYTE_ORDER_MARK + text)
    end

    def without_formula(cell)
      if cell.is_a?(String) && cell.match?(FORMULA_START)
        "'#{cell}"
      else
        cell
      end
    end

    def decimal(cents)
      format("%.2f", cents / 100r)
    end
end
