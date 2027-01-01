require "test_helper"

class VoucherTest < ActiveSupport::TestCase
  SUNDAY = Date.new(2026, 9, 27)

  test "returns the attributes a transaction saves" do
    assert_equal({ name: "coffee", amount_in_cents: -550, occurred_on: Date.new(2026, 9, 26), category: nil, tax_label: nil, shorthand: "coffee 5.50 yesterday" },
      build("coffee 5.50 yesterday").attributes)
  end

  test "matches a hash word to an existing category ignoring case" do
    voucher = build("lunch 12 #FOOD")

    assert_equal categories(:food), voucher.category
    assert_not voucher.inferred?
  end

  test "builds an unsaved category for a new hash word" do
    category = build("taxi 30 #travel").category

    assert_equal [ "travel", users(:one), true ], [ category.name, category.user, category.new_record? ]
  end

  test "money in with nothing to infer from goes to Income, and a new word on money in is an income category" do
    assert_equal categories(:income), build("Bonus +500").category
    assert_nil build("Parking 8").category
    assert_equal [ "Salary", true, true ], build("Bonus +500 #Salary").category.then { |category| [ category.name, category.income?, category.new_record? ] }
  end

  test "money in from a name last spent in a category is a refund to it" do
    assert_equal categories(:food), build("Blue Bottle +5.50").category
  end

  test "matches a hash word only among the user's own categories" do
    category = build("lunch 12 #food", user: users(:two)).category

    assert_equal [ "food", users(:two), true ], [ category.name, category.user, category.new_record? ]
  end

  test "infers the category from the same name ignoring case" do
    voucher = build("BLUE BOTTLE 6")

    assert_equal [ categories(:food), true ], [ voucher.category, voucher.inferred? ]
  end

  test "infers from the latest transaction with that name" do
    cafe = users(:one).categories.create!(name: "Cafe")
    users(:one).transactions.create!(name: "Blue Bottle", amount_in_cents: -600, occurred_on: "2026-10-02", category: cafe)

    assert_equal "Cafe", build("blue bottle 6").category_name
  end

  test "infers the category for shorthand ending in a bare hash" do
    voucher = build("Blue Bottle 6 #")

    assert_equal [ "Blue Bottle", categories(:food), true ], [ voucher.name, voucher.category, voucher.inferred? ]
  end

  test "infers only from the same user's kept transactions" do
    assert_nil build("blue bottle 6", user: users(:two)).category

    transactions(:coffee).discard
    assert_nil build("blue bottle 6").category
  end

  test "infers the category for shorthand still missing its amount" do
    voucher = build("blue bottle")

    assert_equal [ categories(:food), false, [ "Type an amount, like 5.50" ] ], [ voucher.category, voucher.valid?, voucher.errors ]
  end

  test "skips the category lookup when the shorthand has no name" do
    user = users(:one)

    assert_queries_count(0) { assert_nil build("5.50", user:).category }
  end

  test "finds a tax label by its whole name or a start of it" do
    assert_equal [ tax_labels(:medical), tax_labels(:side_work), tax_labels(:side_work) ],
      [ "CVS 5 !med", "CVS 5 !side", "CVS 5 !SideWork" ].map { |shorthand| build(shorthand).tax_label }
  end

  test "refuses a tax word that matches no label and makes none" do
    assert_no_difference "TaxLabel.count" do
      voucher = build("coffee 5 !nope")

      assert_equal [ nil, false, [ "No tax label matches “nope”." ] ], [ voucher.tax_label, voucher.valid?, voucher.errors ]
    end
  end

  test "refuses a tax word that fits two labels" do
    users(:one).tax_labels.create!(name: "Side hustle")

    assert_equal [ "No tax label matches “side”." ], build("coffee 5 !side").errors
  end

  test "lists an unmatched tax word after the other missing parts" do
    assert_equal [ "Type an amount, like 5.50", "No tax label matches “nope”." ], build("coffee !nope").errors
  end

  test "matches a tax word only among the user's own labels" do
    assert_nil build("coffee 5 !side", user: users(:two)).tax_label
  end

  test "asks for the tax label once, and only when the line has a bang word" do
    user = users(:one)

    assert_queries_count(0) do
      [ "coffee 5", "coffee 5 !" ].each { |shorthand| assert_nil build(shorthand, user:).tax_label }
    end
    assert_queries_count(1) do
      voucher = build("coffee 5 !med", user:)
      2.times { voucher.tax_label }
      voucher.valid?
    end
  end

  test "is dated only when the shorthand names a date" do
    assert_equal [ false, true, true, true ],
      [ "coffee 5", "coffee 5 yesterday", "coffee 5 sep 24", "coffee 5 9/24" ].map { |shorthand| build(shorthand).dated? }
  end

  test "reports money in" do
    voucher = build("+2000 paycheck")

    assert_equal [ true, true ], [ voucher.valid?, voucher.money_in? ]
    assert_not build("coffee 5").money_in?
  end

  test "an unsigned amount in an income category is money in" do
    users(:one).transactions.create!(name: "Work payment", amount_in_cents: 349160, occurred_on: "2026-09-15", category: categories(:income))

    assert_equal 349160, build("work payment 3491.60 #income").amount_in_cents
    assert_equal [ 349160, true ], build("work payment 3491.60").then { |voucher| [ voucher.amount_in_cents, voucher.money_in? ] }
    assert_equal [ -5000, categories(:income) ], build("work payment -50").then { |voucher| [ voucher.amount_in_cents, voucher.category ] }
    assert_equal -1200, build("lunch 12 #food").amount_in_cents
  end

  test "runs no query until asked for its category or completion" do
    user = users(:one)

    assert_no_queries { Voucher.new("blue bottle 6", user:, today: SUNDAY, complete: true) }
  end

  test "never writes and reads with at most one query" do
    user = users(:one)

    assert_no_difference [ "Transaction.count", "Category.count" ] do
      assert_queries_count(1) { Voucher.new("taxi 30 #travel", user:, today: SUNDAY).category }
      assert_queries_count(1) { Voucher.new("blue bottle 6", user:, today: SUNDAY).category }
    end
    assert_equal [ "Food", "Income" ], user.categories.order(:name).map(&:name)
  end

  test "completes a typed prefix with the most used kept name in its stored spelling and takes its category" do
    groceries = users(:one).categories.create!(name: "Groceries")
    add "Trader Joe's", "2026-09-01", groceries
    add "Trader Joe's", "2026-09-02", groceries
    add "Trader Vic's", "2026-09-20"

    voucher = complete("tra")
    assert_equal [ "Trader Joe's", "Groceries", [ "Type an amount, like 5.50" ] ], [ voucher.completion, voucher.category_name, voucher.errors ]
  end

  test "breaks a tie in use count with the latest occurred_on" do
    add "Trader Joe's", "2026-09-01"
    add "Trader Vic's", "2026-09-20"

    assert_equal "Trader Vic's", complete("Tra").completion
  end

  test "offers only names longer than the typed shorthand" do
    add "Uber", "2026-09-01"
    add "Uber", "2026-09-02"
    add "Uber Eats", "2026-09-03"

    assert_equal "Uber Eats", complete("Uber").completion
    assert_nil complete("Uber Eats").completion
  end

  test "never offers a discarded name or another user's name" do
    add("Lyft", "2026-09-01").discard
    users(:two).transactions.create!(name: "Lyme Farm", amount_in_cents: -100, occurred_on: "2026-09-01")

    assert_nil complete("Ly").completion
  end

  test "completes only shorthand of two or more letters without amount, date, category, or tax label marks" do
    add "B2 Cafe", "2026-09-01"

    assert_equal [ nil, nil, nil, nil, nil, nil, "Blue Bottle", nil ],
      [ "B", "B2", "Blue #", "Blue @", "Blue $", "Blue !", "  Bl", "Blue Bottle 5" ].map { |shorthand| complete(shorthand).completion }
    assert_nil build("Bl").completion
  end

  test "treats LIKE wildcards in the shorthand as text" do
    add "50% off", "2026-09-01"
    add "5_star", "2026-09-01"

    assert_nil complete("%o").completion
    assert_nil complete("__").completion
  end

  private
    def build(shorthand, user: users(:one))
      Voucher.new(shorthand, user:, today: SUNDAY)
    end

    def complete(shorthand)
      Voucher.new(shorthand, user: users(:one), today: SUNDAY, complete: true)
    end

    def add(name, occurred_on, category = nil)
      users(:one).transactions.create!(name:, amount_in_cents: -100, occurred_on:, category:)
    end
end
