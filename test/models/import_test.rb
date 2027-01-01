require "test_helper"
require "turbo/broadcastable/test_helper"

class ImportTest < ActiveSupport::TestCase
  include Turbo::Broadcastable::TestHelper

  setup do
    @user = users(:one)
  end

  test "an upload reads the file once and keeps its rows, columns, and name" do
    import = Import.find(@user.imports.create!(file: import_file("personal.csv")).id)

    assert_equal [ "personal.csv", %w[ date name category amount excluded note ], 11 ], [ import.filename, import.columns.kinds, import.rows.size ]
    assert_equal [ [ 12, "can't read the amount “abc”" ] ], import.unreadable_rows.map { |row| [ row.number, row.reason ] }
    assert import.draft?
  end

  test "a file it can't use, or no file, leaves a message on file" do
    assert_equal [ "Choose an Excel (.xlsx) or CSV file." ], @user.imports.create(file: upload("receipt.pdf", "%PDF")).errors[:file]
    assert_equal [ "Choose a file." ], @user.imports.create(file: "").errors[:file]
    assert_equal 0, Import.count
  end

  test "the tally counts what Import would add" do
    import = @user.imports.create!(file: import_file("personal.csv"))

    assert_equal [ [ :spent, 9, 337_156 ], [ :refund, 1, -550 ], [ :excluded, 1, 82_000 ] ], import.tally.lines.map { |line| [ line.kind, line.count, line.cents ] }
    assert_equal [ 11, 418_606 ], [ import.tally.adding, import.tally.total_cents ]
  end

  test "money in under a spending word is a refund when it comes to no more than the word's spending" do
    import = @user.imports.create!(file: import_file("personal.csv"))
    coffee = import.category_words.find { |category_word| category_word.word == "Coffee" }

    assert_equal [ 1, nil ], [ coffee.money_in_count, coffee.money_in_name ]
    assert_equal [ 9, 1, 0 ], counts(import.tally, :spent, :refund, :income)

    import.complete

    assert_equal "Coffee", import.transactions.find_by!(name: "Blue Bottle", amount_in_cents: 550).category.name
  end

  test "money in that comes to more than a word's spending defaults to Income" do
    import = @user.imports.create!(file: upload("work.csv", "Date,Name,Category,Amount\n2024-10-01,Laptop stand,work,-50\n2024-10-02,Upwork,work,2000\n2024-10-03,Upwork,work,1500\n"))
    work = import.category_words.first

    assert_equal [ "work", false, 2, "Income" ], [ work.name, work.income?, work.money_in_count, work.money_in_name ]
    assert_equal [ 1, 0, 2 ], counts(import.tally, :spent, :refund, :income)

    import.complete

    assert_equal [ [ "Laptop stand", "work" ], [ "Upwork", "Income" ], [ "Upwork", "Income" ] ],
      import.transactions.order(:occurred_on).map { |transaction| [ transaction.name, transaction.category.name ] }
    assert_equal [ [ "work", false ] ], import.created_categories.pluck(:name, :income)
  end

  test "choosing an income category for a word's money in files it there" do
    import = @user.imports.create!(file: import_file("personal.csv"))

    import.choose_categories([ { word: "Coffee", name: "Coffee", money_in: "Income" } ])
    import = Import.find(import.id)
    coffee = import.category_words.find { |category_word| category_word.word == "Coffee" }

    assert_equal [ "Coffee", "Income" ], [ coffee.name, coffee.money_in_name ]
    assert_equal [ 9, 0, 1 ], counts(import.tally, :spent, :refund, :income)

    import.complete

    assert_equal "Income", import.transactions.find_by!(name: "Blue Bottle", amount_in_cents: 550).category.name
  end

  test "a refund follows the word to its new category and leaves no stray one" do
    import = @user.imports.create!(file: upload("work.csv", "Date,Name,Category,Amount\n2024-10-01,Laptop stand,work,-50\n2024-10-02,Upwork,work,2000\n2024-10-03,Upwork,work,1500\n"))

    import.choose_categories([ { word: "work", name: "work", money_in: "" } ])
    assert_equal [ 1, 2, 0 ], counts(import.tally, :spent, :refund, :income)

    import.choose_categories([ { word: "work", name: "Food" } ])
    work = import.category_words.first

    assert_equal [ "Food", nil ], [ work.name, work.money_in_name ]
    assert_equal [ 1, 2, 0 ], counts(import.tally, :spent, :refund, :income)

    import.complete

    assert_equal [ "Food", "Food", "Food" ], import.transactions.map { |transaction| transaction.category.name }
    assert_equal [], import.created_categories.pluck(:name)
  end

  test "a name-only choice keeps the word's money-in choice, a blank one clears it, a name sets it" do
    import = @user.imports.create!(file: upload("work.csv", "Date,Name,Category,Amount\n2024-10-01,Laptop stand,work,-50\n2024-10-02,Upwork,work,2000\n"))

    import.choose_categories([ { word: "work", name: "work", money_in: "Income" } ])
    assert_equal "Income", import.category_words.first.money_in_name

    import.choose_categories([ { word: "work", name: "work" } ])
    assert_equal "Income", import.category_words.first.money_in_name

    import.choose_categories([ { word: "work", name: "work", money_in: "" } ])
    assert_nil import.category_words.first.money_in_name

    import.choose_categories([ { word: "work", name: "work", money_in: " Income " } ])
    assert_equal "Income", import.category_words.first.money_in_name
  end

  test "a word on No category or on an income category has no money-in choice" do
    import = @user.imports.create!(file: upload("mixed.csv", <<~CSV))
      Date,Name,Category,Amount
      2024-10-01,Coffee,Coffee,-5.50
      2024-10-02,Coffee refund,Coffee,1
      2024-10-03,Pay,Salary,2000
      2024-10-04,Birthday,Gifts,50
      2024-10-05,Gift card,Gifts,-20
    CSV

    import.choose_categories([ { word: "Gifts", name: "" } ])

    assert_equal [ [ "Coffee", true ], [ "Gifts", false ], [ "Salary", false ] ],
      import.category_words.map { |category_word| [ category_word.word, category_word.money_in_choice? ] }.sort

    import.complete

    assert_equal [ [ "Birthday", "Income" ], [ "Gift card", nil ], [ "Pay", "Salary" ] ],
      import.transactions.where(name: [ "Birthday", "Gift card", "Pay" ]).order(:name).map { |transaction| [ transaction.name, transaction.category&.name ] }
  end

  test "a money-in choice that isn't one of the user's income categories keeps money in with the word" do
    import = @user.imports.create!(file: upload("work.csv", "Date,Name,Category,Amount\n2024-10-01,Laptop stand,work,-50\n2024-10-02,Upwork,work,2000\n"))

    [ "Food", "Nope" ].each do |name|
      import.choose_categories([ { word: "work", name: "work", money_in: name } ])

      assert_equal [ nil, 1, 1, 0 ], [ import.category_words.first.money_in_name, *counts(import.tally, :spent, :refund, :income) ]
    end
  end

  test "the tally says what the imported rows count as" do
    import = @user.imports.create!(file: upload("mixed.csv", <<~CSV))
      Date,Name,Category,Amount,Transfer,Excluded
      2024-10-01,Lunch,Food,-12,,
      2024-10-02,Lunch refund,Food,5,,
      2024-10-03,Cashback,Food,3,,yes
      2024-10-04,Laptop stand,work,-50,,
      2024-10-05,Upwork,work,2000,,
      2024-10-06,Pay,,1000,,
      2024-10-07,To savings,,500,yes,
    CSV
    tally = import.tally

    import.complete

    counted = import.transactions.counted
    assert_equal [ 2, 1, 2, 1, 1 ], counts(tally, :spent, :refund, :income, :transfer, :excluded)
    assert_equal [ 2, 1, 2 ], [ counted.spending.money_out.count, counted.spending.money_in.count, counted.incoming.count ]
  end

  test "the tally counts a row landing in an excluded category as excluded" do
    @user.categories.create!(name: "Work", excluded: true)
    import = @user.imports.create!(file: upload("work.csv", <<~CSV))
      Date,Name,Category,Amount
      2024-10-01,Lunch,Food,-12
      2024-10-04,Laptop stand,work,-50
    CSV

    assert_equal [ 1, 1 ], counts(import.tally, :spent, :excluded)

    import.complete

    assert_equal [ "Lunch" ], import.transactions.counted.pluck(:name)
  end

  test "category words list each word on the rows being added, matching the user's own categories" do
    import = @user.imports.create!(file: import_file("personal.csv"))

    assert_equal [ [ "Coffee", 4, "Coffee", false ], [ "Groceries", 3, "Groceries", false ], [ "food", 1, "Food", true ],
                   [ "Fun", 1, "Fun", false ], [ "Housing", 1, "Housing", false ], [ "Travel", 1, "Travel", false ] ],
      import.category_words.map { |category_word| [ category_word.word, category_word.count, category_word.name, category_word.matched? ] }

    import.choose_categories([ { word: "food", name: "Groceries" } ])

    food = import.category_words.find { |category_word| category_word.word == "food" }
    assert food.matched?
    assert_not food.settled?
  end

  test "a new word only on money coming in becomes an income category" do
    import = @user.imports.create!(file: upload("pay.csv", "Date,Name,Category,Amount\n2024-10-01,Coffee,Coffee,-5.50\n2024-10-02,Pay,Salary,2000\n"))

    assert_equal [ [ "Coffee", "Coffee", false ], [ "Salary", "Salary", true ] ],
      import.category_words.map { |category_word| [ category_word.word, category_word.name, category_word.income? ] }
    assert_equal [ 1, 1 ], counts(import.tally, :spent, :income)

    import.complete

    assert_equal [ "Salary", true ], [ import.transactions.find_by!(name: "Pay").category.name, @user.categories.named("Salary").first.income? ]
  end

  test "money in with no category lands in Income, and money in a spending category is a refund" do
    import = @user.imports.create!(file: upload("in.csv", "Date,Name,Category,Amount\n2024-10-01,Pay,,2000\n2024-10-02,Lunch,Food,-12\n2024-10-03,Lunch refund,Food,12\n"))

    assert_equal [ 1, 1, 1 ], counts(import.tally, :spent, :refund, :income)

    import.complete

    assert_equal [ [ "Lunch", "Food" ], [ "Lunch refund", "Food" ], [ "Pay", "Income" ] ],
      import.transactions.order(:name).map { |transaction| [ transaction.name, transaction.category.name ] }
  end

  test "category choices are kept and change the tally: a refund with no category counts as income" do
    import = @user.imports.create!(file: import_file("personal.csv"))

    import.choose_categories([ { word: "Coffee", name: " " }, { word: "Fun", name: " Going  out " } ])
    import = Import.find(import.id)

    assert_equal [ "", "Going out" ], [ import.category_words.first.name, import.category_words.find { |category_word| category_word.word == "Fun" }.name ]
    assert_equal [ 9, 0, 1 ], counts(import.tally, :spent, :refund, :income)
  end

  test "Import adds the rows, creating the categories it needs and using the user's own" do
    import = @user.imports.create!(file: import_file("personal.csv"))

    travel_to Time.utc(2026, 10, 15, 12) do
      import.complete
    end

    assert_equal [ Time.utc(2026, 10, 15, 12), nil ], [ import.reload.completed_at, import.sheet ]
    assert_equal [
      [ "2024-10-01", "Blue Bottle", -550, "Coffee", false, nil ],
      [ "2024-10-01", "Blue Bottle", -550, "Coffee", false, nil ],
      [ "2024-10-01", "Blue Bottle", -550, "Coffee", false, nil ],
      [ "2024-10-02", "Whole Foods", -123_456, "Groceries", false, "big shop" ],
      [ "2024-10-03", "Flight to Tokyo", -82_000, "Travel", true, "work trip" ],
      [ "2024-10-04", "Trader Joe's", -4_210, "Groceries", false, nil ],
      [ "2024-10-05", "Blue Bottle", 550, "Coffee", false, "refund" ],
      [ "2024-10-06", "Rent", -200_000, "Housing", false, nil ],
      [ "2024-10-07", "Groceries", -1_800, "Groceries", false, nil ],
      [ "2024-10-09", "Bookshop", -2_400, "Fun", false, nil ],
      [ "2024-10-10", "Sushi", -3_640, "Food", false, nil ]
    ], @user.transactions.where(import:).order(:occurred_on, :id).map { |transaction|
      [ transaction.occurred_on.iso8601, transaction.name, transaction.amount_in_cents, transaction.category&.name, transaction.excluded?, transaction.note ]
    }
    assert_equal [ "Coffee", "Fun", "Groceries", "Housing", "Travel" ], import.created_categories.order(:name).pluck(:name)
    assert_equal [ 10, 336_606 ], [ import.transactions.spending.count, import.transactions.spent ]
  end

  test "an import knows the day of the newest row it added" do
    import = @user.imports.create!(file: import_file("personal.csv"))
    import.complete

    assert_equal Date.new(2024, 10, 10), import.latest_occurred_on
  end

  test "Import tells the user's open pages to refresh once" do
    import = @user.imports.create!(file: import_file("personal.csv"))

    perform_enqueued_jobs do
      assert_turbo_stream_broadcasts [ @user, :transactions ], count: 1 do
        import.complete
      end
    end
  end

  test "pressing Import twice, even from two requests at once, adds the rows once" do
    import = @user.imports.create!(file: import_file("personal.csv"))
    first, second = Import.find(import.id), Import.find(import.id)

    first.complete
    second.complete
    import.complete

    assert_equal [ 11, true ], [ import.transactions.count, Import.exists?(import.id) ]
    assert import.reload.completed?
  end

  test "importing the same file again adds nothing and leaves no import behind" do
    @user.imports.create!(file: import_file("personal.csv")).complete
    again = @user.imports.create!(file: import_file("personal.csv"))

    assert_equal [ 0, 11 ], [ again.tally.adding, again.tally.already_here.size ]
    assert_no_difference -> { Transaction.count } do
      again.complete
    end
    assert_not Import.exists?(again.id)
    assert_equal 1, @user.imports.count
  end

  test "a newer copy of the file adds only its new rows" do
    @user.imports.create!(file: import_file("personal.csv")).complete
    newer = @user.imports.create!(file: upload("personal.csv", file_fixture("imports/personal.csv").read + "2024-10-11,Blue Bottle,Coffee,5.50,,\n2024-10-11,Blue Bottle,Coffee,5.50,,\n"))

    assert_equal [ 2, 11 ], [ newer.tally.adding, newer.tally.already_here.size ]
    newer.complete
    assert_equal [ [ "2024-10-11", -550 ], [ "2024-10-11", -550 ] ], newer.transactions.map { |transaction| [ transaction.occurred_on.iso8601, transaction.amount_in_cents ] }
  end

  test "a row typed in with the same date, amount, and name is already here, once for each one kept" do
    @user.transactions.create!(name: "blue bottle", amount_in_cents: -550, occurred_on: "2024-10-01")
    @user.transactions.create!(name: "Blue Bottle", amount_in_cents: -550, occurred_on: "2024-10-02").discard
    import = @user.imports.create!(file: upload("coffee.csv", "Date,Name,Amount\n2024-10-01,Blue Bottle,-5.50\n2024-10-01,Blue  Bottle,-5.50\n2024-10-01,Blue Bottle,5.50\n2024-10-02,Blue Bottle,-5.50\n"))

    assert_equal [ 3, 1 ], [ import.tally.adding, import.tally.already_here.size ]
    import.complete
    assert_equal [ [ 1, -550 ], [ 1, 550 ], [ 2, -550 ] ], import.transactions.order(:occurred_on, :amount_in_cents).map { |transaction| [ transaction.occurred_on.day, transaction.amount_in_cents ] }
  end

  test "rows already here are paired with the transaction they match, in file order" do
    have_personal_rows(@user) => { typed:, imported:, banked:, deleted: }
    import = @user.start_import(import_file("personal.csv"))
    tally = import.tally

    assert_equal [ [ "Whole Foods", typed ], [ "Trader Joe's", imported ], [ "Rent", banked ], [ "Groceries", deleted ] ], tally.already_here.map { |row, transaction| [ row.name, transaction ] }
    assert_equal [ 7, 89_140, 329_466, 418_606 ], [ tally.adding, tally.new_cents, tally.already_here_cents, tally.total_cents ]
  end

  test "an identical row typed in twice is matched to two different transactions" do
    first = @user.transactions.create!(name: "Coffee", amount_in_cents: -550, occurred_on: "2024-10-01")
    second = @user.transactions.create!(name: "coffee", amount_in_cents: -550, occurred_on: "2024-10-01")
    import = @user.start_import(upload("coffee.csv", "Date,Name,Amount\n2024-10-01,Coffee,-5.50\n2024-10-01,Coffee,-5.50\n2024-10-01,Coffee,-5.50\n"))

    assert_equal [ first, second ], import.tally.already_here.values
    assert_equal 1, import.tally.adding
  end

  test "the total is checked against the file's own Total row" do
    tally = @user.start_import(import_file("personal.csv")).tally

    assert_equal [ 418_606, :matches ], [ tally.total_cents, tally.total_check ]
  end

  test "a Total row that doesn't add up is named" do
    import = @user.start_import(upload("short.csv", "Date,Name,Amount\n2024-10-01,Coffee,5.50\n2024-10-02,Lunch,12.00\nTotal,,18.00\n"))

    assert_equal Import::StatedTotal.new(tab: nil, cents: 1_800), import.tally.total_check
    assert_equal 1_750, import.tally.total_cents
  end

  test "a file with no Total row has nothing to check" do
    import = @user.start_import(upload("names.csv", "Date,Name,Amount\n2024-10-01,Coffee,5.50\n"))

    assert_nil import.tally.total_check
  end

  test "a workbook's Total row checks its own tab" do
    tally = @user.start_import(import_file("history.xlsx")).tally

    assert_equal [ "2024" ], tally.stated_totals.map(&:tab)
    assert_equal :matches, tally.total_check
  end

  test "the last Total row in a tab is the one that counts" do
    import = @user.start_import(upload("twice.csv", "Date,Name,Amount\n2024-10-01,Coffee,5.50\nTotal,,1.00\n2024-10-02,Lunch,12.00\nTotal,,17.50\n"))

    assert_equal [ 1_750 ], import.tally.stated_totals.map(&:cents)
    assert_equal :matches, import.tally.total_check
  end

  test "a transfer is neither spending nor income and needs no category" do
    import = @user.imports.create!(file: upload("moves.csv", "Date,Name,Amount,Category,Transfer\n2024-10-01,To savings,500,Savings,yes\n2024-10-02,Blue Bottle,5.50,Coffee,\n"))

    assert_equal [ [ :spent, 1, 550 ], [ :transfer, 1, 50_000 ] ], import.tally.lines.map { |line| [ line.kind, line.count, line.cents ] }
    assert_equal [ "Coffee" ], import.category_words.map(&:word)
    import.complete
    assert_equal [ [ "To savings", true, nil ], [ "Blue Bottle", false, "Coffee" ] ], import.transactions.order(:occurred_on).map { |transaction| [ transaction.name, transaction.transfer?, transaction.category&.name ] }
  end

  test "a row the user deleted stays deleted when the file is imported again" do
    import = @user.imports.create!(file: import_file("personal.csv"))
    import.complete
    import.transactions.find_by!(name: "Rent").discard

    again = @user.imports.create!(file: import_file("personal.csv"))

    assert_equal [ 0, 11 ], [ again.tally.adding, again.tally.already_here.size ]
    assert_no_difference -> { Transaction.count } do
      again.complete
    end
  end

  test "an import whose columns aren't chosen yet doesn't add anything" do
    import = @user.imports.create!(file: upload("names.csv", "Name,Amount\nCoffee,5.50\n"))

    import.complete

    assert_equal [ true, [ "Choose a Date column." ] ], [ import.reload.draft?, import.tap(&:valid?).errors[:columns] ]
    assert_equal 0, import.transactions.count
  end

  test "an xlsx workbook imports its yearly tabs" do
    import = @user.imports.create!(file: import_file("history.xlsx"))
    import.complete

    assert_equal [ [ "2023-12-24", "Blue Bottle", -550, "Coffee", false ], [ "2023-12-27", "Whole Foods", -123_456, "Groceries", false ],
                   [ "2023-12-30", "Flight home", -41_200, "Travel", true ], [ "2024-01-02", "Blue Bottle", -550, "Coffee", false ],
                   [ "2024-01-03", "Bookshop", -2_400, "Fun", false ], [ "2024-01-05", "Late dinner", -3_640, "Eating out", false ] ],
      import.transactions.order(:occurred_on).map { |transaction| [ transaction.occurred_on.iso8601, transaction.name, transaction.amount_in_cents, transaction.category.name, transaction.excluded? ] }
  end

  test "Undo removes the rows and the categories only it created, and the same file then imports in full" do
    import = @user.imports.create!(file: import_file("personal.csv"))
    import.complete

    import.undo

    assert_equal [ [ "Blue Bottle", "Paycheck" ], [ "Food", "Income" ], false ],
      [ @user.transactions.order(:name).pluck(:name), @user.categories.order(:name).pluck(:name), Import.exists?(import.id) ]
    again = @user.imports.create!(file: import_file("personal.csv"))
    assert_equal [ 11, 0 ], [ again.tally.adding, again.tally.already_here.size ]
  end

  test "Undo keeps a row a bank sync matched since, and the category it uses" do
    travel_to Time.utc(2026, 10, 6, 18)
    import = @user.imports.create!(file: upload("october.csv", "Date,Name,Category,Amount\n2026-10-02,Grocery store,Groceries,135.50\n2026-10-04,Cake,Treats,12.00\n"))
    import.complete
    activate(connect_simplefin)
    grocery = import.transactions.find_by!(name: "Grocery store")
    assert grocery.bank_transaction.matched?

    import.undo

    assert_equal [ nil, "Groceries", nil ], [ grocery.reload.import_id, grocery.category.name, grocery.category.import_id ]
    assert_not Transaction.exists?(name: "Cake")
    assert_equal [ "Food", "Groceries", "Income" ], @user.categories.order(:name).pluck(:name)
  end

  test "Undo tells the user's open pages to refresh once" do
    import = @user.imports.create!(file: import_file("personal.csv"))
    import.complete

    perform_enqueued_jobs do
      assert_turbo_stream_broadcasts [ @user, :transactions ], count: 1 do
        import.undo
      end
    end
  end

  test "Start over drops a draft" do
    import = @user.imports.create!(file: import_file("personal.csv"))

    import.undo

    assert_not Import.exists?(import.id)
    assert_equal 2, Transaction.count
  end

  test "the database holds one draft per user and a sheet only while drafting" do
    import = @user.imports.create!(file: import_file("personal.csv"))

    assert_raises(ActiveRecord::RecordNotUnique) { Import.create!(user: @user, file: import_file("bank.csv")) }
    assert_raises(ActiveRecord::StatementInvalid) { import.update_columns(completed_at: Time.current) }
  end

  test "Undo deletes its receipts with the rows and leaves no attachment, record or file" do
    import = @user.start_import(import_file("personal.csv"))
    import.complete
    kept, deleted, labelled = import.transactions.order(:id).first(3)
    give_receipt(kept)
    give_receipt(deleted, JPEG)
    deleted.discard
    labelled.label_for_taxes(tax_labels(:medical))

    assert_equal [ 1, 1 ], [ import.receipts_lost_to_undo, import.tax_labels_lost_to_undo ]

    perform_enqueued_jobs { import.undo }

    assert_equal [ 0, 0, [] ], [ ActiveStorage::Attachment.count, ActiveStorage::Blob.count, stored_keys ]
  end

  test "Undo neither counts nor deletes the receipt of a row it leaves behind" do
    import = @user.start_import(import_file("personal.csv"))
    import.complete
    banked = import.transactions.order(:id).first
    access = connect_simplefin(@user)
    access.bank_accounts.find_by!(external_id: "Demo Checking").bank_transactions.create!(simplefin_sync: access.syncs.create!, transaction_id: banked.id, external_id: "banked",
      amount_in_cents: banked.amount_in_cents, occurred_on: banked.occurred_on, description: "Banked", name_key: "banked", matched: true)
    receipt = give_receipt(banked)
    banked.label_for_taxes(tax_labels(:medical))

    assert_equal [ 0, 0 ], [ import.receipts_lost_to_undo, import.tax_labels_lost_to_undo ]

    perform_enqueued_jobs { import.undo }

    assert_equal receipt, Transaction.find(banked.id).receipt.blob
    assert_equal [ receipt.key ], stored_keys
  end

  test "an undo that fails partway deletes no file" do
    import = @user.start_import(import_file("personal.csv"))
    import.complete
    receipt = give_receipt(import.transactions.first)
    import.define_singleton_method(:destroy!) { raise ActiveRecord::RecordNotDestroyed, "the disk is full" }

    assert_no_difference [ -> { Transaction.count }, -> { ActiveStorage::Attachment.count }, -> { ActiveStorage::Blob.count } ] do
      assert_raises(ActiveRecord::RecordNotDestroyed) { import.undo }
    end

    assert_no_enqueued_jobs only: ActiveStorage::PurgeJob
    assert_equal [ receipt.key ], stored_keys
  end

  private
    def counts(tally, *kinds)
      by_kind = tally.lines.to_h { |line| [ line.kind, line.count ] }
      kinds.map { |kind| by_kind.fetch(kind, 0) }
    end
end
