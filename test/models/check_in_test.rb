require "test_helper"
require "turbo/broadcastable/test_helper"

class CheckInTest < ActiveSupport::TestCase
  include Turbo::Broadcastable::TestHelper

  setup do
    travel_to Time.utc(2027, 1, 2, 18)
    @user = users(:one)
    @user.transactions.destroy_all
    @food = categories(:food)
    @pets = @user.categories.create!(name: "Pets")
  end

  test "totals the month the way the Overview does, and takes a refund-heavy category's refund off the total without a line" do
    add 500_000, "2026-12-01", "Pay"
    add(-200_000, "2026-12-02", "Dinner", @food)
    add(-3_000, "2026-12-03", "Collar", @pets)
    add 10_000, "2026-12-04", "Vet refund", @pets
    add(-4_000, "2026-12-05", "Mystery")
    add(-9_000, "2026-12-06", "Reimbursed", @food)
    @user.transactions.last.exclude

    check_in = check_in_for("2026-12")

    assert_equal [ 500_000, 197_000, 303_000 ], [ check_in.income, check_in.spent, check_in.net ]
    assert_equal [ [ "Food", 200_000 ], [ "Uncategorized", 4_000 ] ], check_in.lines.map { |line| [ line.label, line.spent ] }
  end

  test "usual is the median month of the six before, leaving out the months before the first transaction" do
    add(-300_000, "2026-10-10", "Rent", @food)
    assert_nil check_in_for("2026-12").usual_spent

    add(-310_000, "2026-11-10", "Rent", @food)

    assert_equal 305_000, check_in_for("2026-12").usual_spent
    add(-1_000, "2026-12-10", "Rent", @food)
    assert_equal 305_000, check_in_for("2026-12").lines.sole.usual
    assert_equal 305_000, Category::Usage.new(@user, Category::Span.from({ month: "2026-12" }, today: Date.current)).usual(@food)
  end

  test "usual is taken over whole months, not added up from each category's usual" do
    { "2026-09" => [ 100_000, 0 ], "2026-10" => [ 0, 100_000 ], "2026-11" => [ 100_000, 0 ] }.each do |month, (food, pets)|
      add(-food, "#{month}-10", "Food", @food) if food.positive?
      add(-pets, "#{month}-10", "Pets", @pets) if pets.positive?
    end
    add(-100_000, "2026-12-10", "Food", @food)

    check_in = check_in_for("2026-12")

    assert_equal [ 100_000, 0 ], [ check_in.usual_spent, check_in.difference ]
  end

  test "names the category that makes up at least half the difference, and none within $25 of usual" do
    [ "2026-10", "2026-11" ].each do |month|
      add(-20_000, "#{month}-10", "Food", @food)
      add(-6_000, "#{month}-11", "Pets", @pets)
    end
    add(-20_000, "2026-12-10", "Food", @food)
    add(-48_600, "2026-12-11", "Vet", @pets)

    assert_equal [ 42_600, "Pets" ], check_in_for("2026-12").then { |check_in| [ check_in.difference, check_in.mostly.name ] }

    @user.transactions.find_by!(name: "Vet").update!(amount_in_cents: -8_500)

    assert_equal [ 2_500, nil ], check_in_for("2026-12").then { |check_in| [ check_in.difference, check_in.mostly ] }
  end

  test "names a category that had nothing this month when it moved the most" do
    travel = @user.categories.create!(name: "Travel")
    [ "2026-10", "2026-11" ].each do |month|
      add(-90_000, "#{month}-05", "Trip", travel)
      add(-60_000, "#{month}-06", "Food", @food)
      add(-10_000, "#{month}-07", "Pets", @pets)
    end
    add(-10_000, "2026-12-06", "Food", @food)
    add(-110_000, "2026-12-07", "Vet", @pets)

    check_in = check_in_for("2026-12")

    assert_equal [ -40_000, "Travel" ], [ check_in.difference, check_in.mostly.name ]
    assert_equal [ "Pets", "Food" ], check_in.lines.map(&:label)
  end

  test "names no category when none makes up half the difference" do
    bills, fun = [ "Bills", "Fun" ].map { |name| @user.categories.create!(name:) }
    [ "2026-10", "2026-11" ].each do |month|
      [ @food, @pets, bills, fun ].each { |category| add(-10_000, "#{month}-10", category.name, category) }
    end
    [ @food, @pets, bills, fun ].each { |category| add(-6_000, "2026-12-10", category.name, category) }

    assert_equal [ -16_000, nil ], check_in_for("2026-12").then { |check_in| [ check_in.difference, check_in.mostly ] }
  end

  test "lists every recurring charge by its date after the month, reading nothing later" do
    { "Rent" => [ 1, -200_000 ], "Gym" => [ 25, -4_000 ], "Netflix" => [ 21, -1_500 ], "Water" => [ 28, -5_000 ] }.each do |name, (day, cents)|
      [ 10, 11, 12 ].each { |month| add(cents, "2026-#{month}-#{format("%02d", day)}", name) }
    end
    add(-9_999, "2027-01-01", "Rent")

    check_in = check_in_for("2026-12")

    assert_equal [ [ "Rent", Date.new(2027, 1, 1) ], [ "Netflix", Date.new(2027, 1, 21) ], [ "Gym", Date.new(2027, 1, 25) ], [ "Water", Date.new(2027, 1, 28) ] ],
      check_in.coming_up.map { |charge| [ charge.name, check_in.due_on(charge) ] }
    assert_equal [ 210_500, 200_000 ], [ check_in.coming_up_total, check_in.coming_up.first.amount ]
  end

  test "counts a possible duplicate only in the month of its latest transaction" do
    add_possible_duplicate typed_on: "2026-11-30", bank_on: "2026-12-01", cents: -1_234
    add_possible_duplicate typed_on: "2026-12-31", bank_on: "2027-01-01", cents: -5_678

    assert_equal [ 0, 1 ], [ check_in_for("2026-11"), check_in_for("2026-12") ].map(&:possible_duplicates_count)
  end

  test "keeps a month's possible duplicate when a closer bank row arrives the month after" do
    add_possible_duplicate typed_on: "2026-12-30", bank_on: "2026-12-27", cents: -1_234
    assert_equal 1, check_in_for("2026-12").possible_duplicates_count

    add_bank_row bank_on: "2027-01-01", cents: -1_234

    assert_equal 1, check_in_for("2026-12").possible_duplicates_count
  end

  test "last month is ready only with two full months of history" do
    add(-100, "2026-12-10", "Coffee", @food)
    assert_nil ready

    add(-100, "2026-11-10", "Coffee", @food)

    assert_equal Period.month("2026-12", today: Date.current), ready.month
  end

  test "last month is not ready without a transaction in it" do
    [ "2026-10-10", "2026-11-10", "2027-01-01" ].each { |on| add(-100, on, "Coffee", @food) }

    assert_nil ready
  end

  test "across the turn of the year only last month is brought up, done or not" do
    [ "2026-11-10", "2026-12-10", "2027-01-10" ].each { |on| add(-100, on, "Coffee", @food) }
    assert_equal Date.new(2026, 12, 1), ready.month.first_day

    travel_to Time.utc(2027, 2, 1, 18)
    assert_equal Date.new(2027, 1, 1), ready.month.first_day

    check_in_for("2026-12").finish
    assert_equal Date.new(2027, 1, 1), ready.month.first_day

    travel_to Time.utc(2027, 3, 1, 18)
    assert_nil ready
  end

  test "finishing twice keeps one row, and opening again brings the month back with its answers" do
    [ "2026-10-10", "2026-11-10" ].each { |on| add(-100, on, "Coffee", @food) }
    add(-20_000, "2026-12-10", "Couch", @food)
    check_in_for("2026-12").answer(kind: "large_purchase", name: "couch", amount_in_cents: 20_000, to_cancel: false)

    2.times { check_in_for("2026-12").finish }

    assert_equal 1, @user.check_in_completions.count
    assert check_in_for("2026-12").done?
    assert_not check_in_for("2026-11").done?
    assert_nil ready

    check_in_for("2026-12").reopen

    assert_not check_in_for("2026-12").done?
    assert_equal [ "large_purchase" ], check_in_for("2026-12").findings.filter_map { |finding| finding.answer&.kind }
    assert ready.started?
  end

  test "finishing and opening again refresh the user's other pages" do
    check_in = check_in_for("2026-12")

    assert_turbo_stream_broadcasts [ @user, :transactions ], count: 1 do
      check_in.finish
    end
    assert_turbo_stream_broadcasts [ @user, :transactions ], count: 1 do
      check_in.reopen
    end
    assert_no_turbo_stream_broadcasts [ users(:two), :transactions ] do
      check_in.finish
    end
  end

  test "a finished month stays done and its net follows a transaction added later" do
    add(-100, "2026-12-10", "Coffee", @food)
    check_in_for("2026-12").finish

    add(-900, "2026-12-11", "Lunch", @food)

    assert_equal [ true, -1_000 ], check_in_for("2026-12").then { |check_in| [ check_in.done?, check_in.net ] }
  end

  test "counts a step for each finding and one for everything having a category" do
    [ "2026-10-10", "2026-11-10" ].each { |on| add(-100, on, "Coffee", @food) }
    add(-20_000, "2026-12-10", "Couch", @food)
    mystery = add(-500, "2026-12-11", "Mystery")

    assert_equal [ 2, 0, 2, false ], steps_for("2026-12")

    mystery.categorize_as(category: "Food", transfer: "0")
    assert_equal [ 2, 1, 1, false ], steps_for("2026-12")

    check_in_for("2026-12").answer(kind: "large_purchase", name: "couch", amount_in_cents: 20_000, to_cancel: false)
    assert_equal [ 2, 2, 0, true ], steps_for("2026-12")
  end

  test "keeps a charge to cancel listed when its price jumped too far to be coming up" do
    [ "2026-09-07", "2026-10-07", "2026-11-07" ].each { |on| add(-1_549, on, "Netflix") }
    add(-2_499, "2026-12-07", "NETFLIX")
    check_in_for("2026-12").answer(kind: "price_increase", name: "netflix", amount_in_cents: 2_499, to_cancel: true)

    check_in = check_in_for("2026-12")

    assert_empty check_in.coming_up
    assert_equal [ [ "NETFLIX", 2_499 ] ], check_in.still_to_cancel.map { |charge| [ charge.name, charge.amount_in_cents ] }
  end

  test "lists to cancel only what this check-in was told, until a later one says got it" do
    keep("2026-11-01", "gym", to_cancel: true, answered_on: "2026-12-02")
    keep("2026-12-01", "netflix", to_cancel: true, answered_on: "2027-01-02")
    keep("2026-12-01", "spotify", to_cancel: false, answered_on: "2027-01-02")

    assert_equal [ "netflix" ], check_in_for("2026-12").still_to_cancel.map(&:name)

    keep("2027-01-01", "netflix", to_cancel: false, answered_on: "2027-02-02")

    assert_empty check_in_for("2026-12").still_to_cancel
  end

  test "asks about taxes only of someone who has labelled something, as one more step" do
    add(-1_000, "2026-11-10", "Red Cross", @food)
    add(-2_000, "2026-12-10", "Red Cross", @food)

    assert_equal [ 1, 1, 0, false ], steps_for("2026-12")
    assert_not check_in_for("2026-12").asks_about_taxes?

    @user.transactions.find_by!(amount_in_cents: -1_000).label_for_taxes(tax_labels(:donations))

    assert_equal [ 2, 1, 1, false ], steps_for("2026-12")
    assert_equal [ [ -2_000, "Donations" ] ], check_in_for("2026-12").tax_suggestions.map { |suggestion| [ suggestion.transaction.amount_in_cents, suggestion.tax_label.name ] }

    @user.transactions.find_by!(amount_in_cents: -2_000).leave_out_of_taxes

    assert_equal [ 2, 2, 0, false ], steps_for("2026-12")
  end

  private
    def ready
      CheckIn.ready_for(@user, today: Date.current)
    end

    def steps_for(month)
      check_in = check_in_for(month)
      [ check_in.step_count, check_in.looked_at_count, check_in.left_count, check_in.started? ]
    end

    def keep(month, name, to_cancel:, answered_on:)
      @user.check_in_answers.create!(month:, kind: "price_increase", name:, amount_in_cents: 1_000, to_cancel:, answered_on:)
    end

    def check_in_for(month)
      CheckIn.new(@user, Period.month(month, today: Date.current))
    end

    def add(cents, occurred_on, name, category = nil)
      @user.transactions.create!(name:, amount_in_cents: cents, occurred_on:, category:)
    end

    def add_possible_duplicate(typed_on:, bank_on:, cents:)
      add_bank_row(bank_on:, cents:)
      add(cents, typed_on, "Typed #{cents}")
    end

    def add_bank_row(bank_on:, cents:)
      access = @user.simplefin_access || @user.create_simplefin_access!(status: :active)
      account = access.bank_accounts.find_or_create_by!(external_id: "checking") { |new| new.assign_attributes(name: "Checking", currency: "USD") }
      sync = access.syncs.create!(finished_at: Time.current)
      row = add(cents, bank_on, "BANK ROW #{cents}")
      account.bank_transactions.create!(simplefin_sync: sync, transaction_id: row.id, external_id: "row#{cents} #{bank_on}", amount_in_cents: cents, occurred_on: bank_on, description: "BANK ROW", name_key: "bank row #{cents}")
    end
end
