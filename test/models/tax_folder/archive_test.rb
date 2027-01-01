require "test_helper"

class TaxFolder::ArchiveTest < ActiveSupport::TestCase
  setup do
    travel_to Time.utc(2027, 1, 2, 18)
    @user = users(:one)
    @user.transactions.destroy_all
    @donations = tax_labels(:donations)
    @medical = tax_labels(:medical)
    @side_work = tax_labels(:side_work)
    @health = @user.categories.create!(name: "Health")
  end

  teardown do
    @archive&.close!
  end

  test "lists each transaction by label and then date, with money out and money in apart" do
    pharmacy = add(-2_410, "2026-04-19", "CVS", @medical, category: @health, note: "Flu shot")
    add(-1_000, "2026-02-01", "Dentist", @medical)
    add(432_000, "2026-06-01", "Client", @side_work)
    give_receipt(pharmacy, JPEG)

    assert_equal [
      [ "Date", "Name", "Label", "Money out", "Money in", "Currency", "Category", "Note", "Bank account", "Receipt" ],
      [ "2026-02-01", "Dentist", "Medical", "10.00", nil, "USD", nil, nil, nil, nil ],
      [ "2026-04-19", "CVS", "Medical", "24.10", nil, "USD", "Health", "Flu shot", nil, "Receipts/Medical/2026-04-19 CVS 24.10.jpg" ],
      [ "2026-06-01", "Client", "Side work", nil, "4320.00", "USD", nil, nil, nil, nil ]
    ], csv("Transactions.csv")
  end

  test "names the bank account of a bank row" do
    access = @user.create_simplefin_access!(status: :active)
    account = access.bank_accounts.create!(external_id: "checking", name: "Checking", institution: "Acme", currency: "USD")
    row = add(-100, "2026-01-01", "BANK ROW", @medical)
    account.bank_transactions.create!(transaction_id: row.id, simplefin_sync: access.syncs.create!,
      external_id: "1", amount_in_cents: -100, occurred_on: "2026-01-01", description: "BANK ROW", name_key: "bank row")

    assert_equal account.full_name, csv("Transactions.csv").second[8]
  end

  test "totals each label as the page does, and matches the transactions added up" do
    give_receipt add(-2_410, "2026-04-19", "CVS", @medical)
    add(-5_000, "2026-05-01", "Dentist", @medical)
    add(432_000, "2026-06-01", "Client", @side_work)
    add(-26_388, "2026-06-02", "Design software", @side_work).exclude

    summary = csv("Summary.csv")

    assert_equal [
      [ "Label", "Transactions", "Money out", "Money in", "Receipts", "Receipts missing" ],
      [ "Donations", "0", "0.00", "0.00", "0", "0" ],
      [ "Medical", "2", "74.10", "0.00", "1", "1" ],
      [ "Side work", "2", "263.88", "4320.00", "0", "2" ],
      [ "Total", "4", "337.98", "4320.00", "1", "3" ]
    ], summary

    rows = csv("Transactions.csv").drop(1)
    assert_equal folder.spent, cents(rows.map { |row| row[3] })
    assert_equal folder.money_in, cents(rows.map { |row| row[4] })
    assert_equal summary.last[2..3], [ "337.98", "4320.00" ]
  end

  test "puts every receipt under its label, with the ending of its type" do
    receipts = { "photo.PNG" => [ JPEG, "jpg" ], "scan" => [ PNG, "png" ], "page.pdf" => [ WEBP, "webp" ], "bill.jpg" => [ PDF, "pdf" ] }
    receipts.each.with_index(1) do |(uploaded, (bytes, _)), day|
      give_receipt add(-100 * day, "2026-01-0#{day}", "Shop", @medical), bytes, name: uploaded
    end

    paths = csv("Transactions.csv").drop(1).map(&:last)

    assert_equal receipts.values.map.with_index(1) { |(_, ending), day| "Receipts/Medical/2026-01-0#{day} Shop #{day}.00.#{ending}" }, paths
    assert_equal receipts.values.map(&:first), paths.map { |path| contents(path) }
    assert_equal [ "Summary.csv", "Transactions.csv", *paths ].sort, entry_names.sort
  end

  test "keeps two receipts from the same shop, day and amount apart, whatever their case" do
    give_receipt add(-2_410, "2026-04-19", "CVS", @medical), JPEG
    give_receipt add(-2_410, "2026-04-19", "CVS", @medical), "#{JPEG}second".b
    give_receipt add(-2_410, "2026-04-19", "cvs", @medical), "#{JPEG}third".b

    paths = csv("Transactions.csv").drop(1).map(&:last)

    assert_equal [ "Receipts/Medical/2026-04-19 CVS 24.10.jpg", "Receipts/Medical/2026-04-19 CVS 24.10 (2).jpg", "Receipts/Medical/2026-04-19 cvs 24.10 (3).jpg" ], paths
    assert_equal [ JPEG, "#{JPEG}second".b, "#{JPEG}third".b ], paths.map { |path| contents(path) }
  end

  test "makes names and labels harmless as file names" do
    passwd = @user.tax_labels.create!(name: "../../etc")
    give_receipt add(-100, "2026-01-01", "../../etc/passwd", passwd)
    give_receipt add(-100, "2026-01-02", "a\\b:c*d?e\"f<g>h|i\tj\nk", passwd)
    give_receipt add(-100, "2026-01-03", "Café #{"é" * 200}", @medical)
    %w[ a b ].each do |ending|
      give_receipt add(-100, "2026-01-04", "Shop", @user.tax_labels.create!(name: "#{"x" * 60}#{ending}"))
    end

    receipts = entry_names.grep(/\AReceipts/).sort

    assert_equal [
      "Receipts/-..-etc/2026-01-01 -..-etc-passwd 1.00.pdf",
      "Receipts/-..-etc/2026-01-02 a-b-c-d-e-f-g-h-i-j-k 1.00.pdf",
      "Receipts/Medical/2026-01-03 Café #{"é" * 27} 1.00.pdf",
      "Receipts/#{"x" * 60}/2026-01-04 Shop 1.00.pdf",
      "Receipts/#{"x" * 60} (2)/2026-01-04 Shop 1.00.pdf"
    ].sort, receipts.sort
    assert_equal receipts, csv("Transactions.csv").drop(1).map(&:last).sort
  end

  test "keeps text from running as a formula, and leaves numbers alone" do
    label = @user.tax_labels.create!(name: "+Work")
    category = @user.categories.create!(name: "@Home")
    [ "=1+1", "+44", "-2", "@SUM(A1)", "\tTab", "\rReturn" ].each.with_index(1) do |name, day|
      add(-100, "2026-01-0#{day}", name, label, category:, note: "=HYPERLINK(\"x\")")
    end

    rows = csv("Transactions.csv").drop(1)

    assert_equal [ "'=1+1", "'+44", "'-2", "'@SUM(A1)", "'\tTab", "'\rReturn" ], rows.map(&:second)
    assert_equal [ [ "'+Work", "1.00", "'@Home", "'=HYPERLINK(\"x\")" ] ], rows.map { |row| row.values_at(2, 3, 6, 7) }.uniq
    assert_equal "'+Work", csv("Summary.csv").second.first
    assert_includes @user.transactions.to_csv, ",=1+1,"
  end

  test "marks both files and the file names as UTF-8" do
    give_receipt add(-100, "2026-01-01", "Cafe\u0301", @medical)

    Zip::File.open(archive.path) do |zip|
      [ "Summary.csv", "Transactions.csv" ].each do |name|
        assert zip.read(name).b.start_with?("\xEF\xBB\xBF".b), name
      end
      assert zip.entries.all? { |entry| entry.gp_flags.anybits?(0x800) }
    end
    assert_includes entry_names, "Receipts/Medical/2026-01-01 Caf\u00E9 1.00.pdf"
  end

  test "says which receipt is gone from disk and keeps the rest" do
    lost = add(-100, "2026-01-01", "Lost", @medical)
    kept = add(-200, "2026-01-02", "Kept", @medical)
    blob = give_receipt(lost)
    give_receipt(kept, JPEG)
    blob.service.delete(blob.key)

    assert_equal [ "File missing", "Receipts/Medical/2026-01-02 Kept 2.00.jpg" ], csv("Transactions.csv").drop(1).map(&:last)
    assert_equal [ "Receipts/Medical/2026-01-02 Kept 2.00.jpg", "Summary.csv", "Transactions.csv" ], entry_names.sort
  end

  test "leaves out deleted transactions, other years and other people" do
    add(-100, "2026-01-01", "Mine", @medical)
    deleted = add(-200, "2026-01-02", "Deleted", @medical)
    give_receipt(deleted)
    deleted.discard
    add(-300, "2025-01-02", "Last year", @medical)
    add(-400, "2026-01-03", "Unlabelled", nil)
    theirs = users(:two).transactions.create!(amount_in_cents: -500, occurred_on: "2026-01-04", name: "Theirs", tax_label: users(:two).tax_labels.create!(name: "Theirs"))
    give_receipt(theirs)

    assert_equal [ "Mine" ], csv("Transactions.csv").drop(1).map(&:second)
    assert_equal [ "Summary.csv", "Transactions.csv" ], entry_names.sort
    assert_equal [ "Total", "1", "1.00", "0.00", "0", "1" ], csv("Summary.csv").last
  end

  test "asks the database the same questions however many rows there are" do
    account = @user.create_simplefin_access!(status: :active).bank_accounts.create!(external_id: "checking", name: "Checking", currency: "USD")
    sync = account.simplefin_access.syncs.create!
    bank_row = lambda do |index|
      row = add(-100, "2026-01-01", "Shop #{index}", @medical, category: @health)
      account.bank_transactions.create!(transaction_id: row.id, simplefin_sync: sync, external_id: index.to_s,
        amount_in_cents: -100, occurred_on: "2026-01-01", description: "Shop", name_key: "shop")
      give_receipt(row)
    end
    bank_row.call(0)
    few = count_queries { folder.zip.close! }

    (1..5).each { |index| bank_row.call(index) }

    assert_equal few, count_queries { folder.zip.close! }
  end

  test "a zip that fails partway leaves no file behind" do
    row = add(-2_410, "2026-04-19", "CVS", @medical)
    give_receipt(row)
    stored = ActiveStorage::Blob.service.path_for(row.receipt.key)
    File.chmod(0, stored)

    Dir.mktmpdir do |directory|
      with_temporary_files_in(directory) do
        assert_raises(Errno::EACCES) { TaxFolder.new(@user, 2026).zip }
      end

      assert_empty Dir.children(directory)
    end
  ensure
    File.chmod(0o600, stored)
  end

  private
    def with_temporary_files_in(directory)
      before = ENV["TMPDIR"]
      ENV["TMPDIR"] = directory
      yield
    ensure
      ENV["TMPDIR"] = before
    end

    def add(cents, date, name, tax_label, category: nil, note: nil)
      @user.transactions.create!(amount_in_cents: cents, occurred_on: date, name:, tax_label:, category:, note:)
    end

    def folder
      TaxFolder.new(User.find(@user.id), 2026)
    end

    def archive
      @archive ||= folder.zip
    end

    def entry_names
      Zip::File.open(archive.path) { |zip| zip.entries.map { |entry| entry.name.dup.force_encoding(Encoding::UTF_8) } }
    end

    def contents(path)
      Zip::File.open(archive.path) { |zip| zip.find_entry(path).get_input_stream.read.b }
    end

    def csv(name)
      CSV.parse(contents(name).force_encoding(Encoding::UTF_8).delete_prefix("\uFEFF"))
    end

    def cents(column)
      column.compact.sum { |value| (BigDecimal(value) * 100).to_i }
    end
end
