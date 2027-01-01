require "test_helper"

class CheckIn::FindingsTest < ActiveSupport::TestCase
  setup do
    travel_to Time.utc(2027, 1, 2, 18)
    @user = users(:one)
    @user.transactions.destroy_all
    @food = categories(:food)
    @pets = @user.categories.create!(name: "Pets")
  end

  test "a charge that went up is one price increase, however far it jumped" do
    { "Netflix" => 1_799, "Gym" => 2_499 }.each do |name, cents|
      charge name, 1_549, months: %w[ 2026-09 2026-10 2026-11 ]
      add(-cents, "2026-12-07", name)
    end

    assert_equal [ [ "price_increase", "Gym", 2_499, 1_549 ], [ "price_increase", "Netflix", 1_799, 1_549 ] ],
      findings_in("2026-12").map { |finding| [ finding.kind, finding.name, finding.amount_in_cents, finding.previous_amount_in_cents ] }
  end

  test "a rise under $1.00 is not a price increase" do
    charge "Small", 1_000, months: %w[ 2026-09 2026-10 2026-11 ]
    add(-1_099, "2026-12-07", "Small")

    assert_empty findings_in("2026-12")

    @user.transactions.find_by!(amount_in_cents: -1_099).update!(amount_in_cents: -1_100)

    assert_equal [ "price_increase" ], findings_in("2026-12").map(&:kind)
  end

  test "a rise under 2% of the last amount is not a price increase" do
    charge "Big", 10_000, months: %w[ 2026-09 2026-10 2026-11 ]
    add(-10_199, "2026-12-07", "Big")

    assert_empty findings_in("2026-12")

    @user.transactions.find_by!(amount_in_cents: -10_199).update!(amount_in_cents: -10_200)

    assert_equal [ "price_increase" ], findings_in("2026-12").map(&:kind)
  end

  test "the smallest charge of the month is the one compared" do
    charge "Netflix", 1_549, months: %w[ 2026-09 2026-10 2026-11 ]
    add(-1_549, "2026-12-07", "Netflix")
    add(-4_000, "2026-12-20", "Netflix")

    assert_empty findings_in("2026-12")
  end

  test "four price increases show the three largest rises, and answering one brings in no fourth" do
    { "One" => 100, "Two" => 200, "Three" => 300, "Four" => 400 }.each do |name, rise|
      charge name, 1_000, months: %w[ 2026-09 2026-10 2026-11 ]
      add(-1_000 - rise, "2026-12-07", name)
    end

    assert_equal %w[ Four Three Two ], findings_in("2026-12").map(&:name)

    check_in_for("2026-12").answer(kind: "price_increase", name: "four", amount_in_cents: 1_400, to_cancel: false)

    assert_equal [ [ "Four", true ], [ "Three", false ], [ "Two", false ] ], findings_in("2026-12").map { |finding| [ finding.name, finding.answer.present? ] }
  end

  test "a purchase is large from $100.00, not from $99.99" do
    history
    add(-9_999, "2026-12-07", "Vet", @pets)

    assert_empty findings_in("2026-12")

    @user.transactions.find_by!(name: "Vet").update!(amount_in_cents: -10_000)

    finding = findings_in("2026-12").sole
    assert_equal [ "large_purchase", "Vet", 10_000, "Pets", 0 ], [ finding.kind, finding.name, finding.amount_in_cents, finding.category.name, finding.usual ]
  end

  test "a purchase is large only when it beats its category's usual month" do
    charge "Kibble", 20_000, months: %w[ 2026-10 2026-11 ], category: @pets
    add(-20_000, "2026-12-07", "Crate", @pets)

    assert_empty findings_in("2026-12")

    @user.transactions.find_by!(name: "Crate").update!(amount_in_cents: -20_001)

    assert_equal [ "Crate" ], findings_in("2026-12").map(&:name)
  end

  test "nothing is large before there are two full months of history" do
    add(-100, "2026-11-01", "Coffee", @food)
    add(-48_600, "2026-12-07", "Vet", @pets)

    assert_empty findings_in("2026-12")

    add(-100, "2026-10-01", "Coffee", @food)

    assert_equal [ "Vet" ], findings_in("2026-12").map(&:name)
  end

  test "a purchase without a category, a recurring charge, a transfer and an excluded one are never large" do
    history
    charge "Rent", 200_000, months: %w[ 2026-09 2026-10 2026-11 2026-12 ], category: @food
    add(-50_000, "2026-12-07", "Mystery")
    add(-60_000, "2026-12-08", "Savings").update!(transfer: true)
    add(-70_000, "2026-12-09", "Reimbursed", @food).exclude

    assert_empty findings_in("2026-12")
  end

  test "purchases with one name in a month are one finding, and only three large ones show" do
    history
    { "Vet" => [ 40_000, 40_000, 15_000 ], "Sofa" => [ 30_000 ], "Bike" => [ 20_000 ], "Lamp" => [ 11_000 ] }.each do |name, amounts|
      amounts.each { |cents| add(-cents, "2026-12-07", name, @pets) }
    end

    assert_equal [ [ "Vet", 40_000 ], [ "Sofa", 30_000 ], [ "Bike", 20_000 ] ], findings_in("2026-12").map { |finding| [ finding.name, finding.amount_in_cents ] }
  end

  test "a charge seen three months running is new, when its history reaches back further, only in the third month" do
    add(-100, "2026-09-15", "Coffee")
    charge "Duolingo", 1_299, months: %w[ 2026-10 2026-11 2026-12 ]

    finding = findings_in("2026-12").sole
    assert_equal [ "new_monthly_charge", "Duolingo", 1_299, Date.new(2026, 10, 7) ], [ finding.kind, finding.name, finding.amount_in_cents, finding.since ]

    travel_to Time.utc(2027, 2, 2, 18)
    add(-1_299, "2027-01-07", "Duolingo")

    assert_empty findings_in("2027-01")
  end

  test "a charge is not new when nothing shows the month before it was ever visible" do
    charge "Duolingo", 1_299, months: %w[ 2026-10 2026-11 2026-12 ]

    assert_empty findings_in("2026-12")
  end

  test "a bank connected today with 90 days of history shows no new monthly charges, unless that account reaches back further" do
    add(-100, "2026-09-15", "Typed coffee")
    card = bank_account("Card")
    %w[ 2026-10-07 2026-11-07 2026-12-07 ].each { |on| add_from_bank(card, -1_299, on, "Duolingo") }

    assert_empty findings_in("2026-12")

    add_from_bank(card, -100, "2026-09-15", "Coffee")

    assert_equal [ "new_monthly_charge" ], findings_in("2026-12").map(&:kind)
  end

  test "a cancelled charge is flagged when it charges after the answer, and Got it ends it" do
    travel_to Time.utc(2027, 1, 10, 18)
    charge "Netflix", 1_549, months: %w[ 2026-09 2026-10 2026-11 ]
    add(-1_799, "2026-12-07", "Netflix")
    check_in_for("2026-12").answer(kind: "price_increase", name: "netflix", amount_in_cents: 1_799, to_cancel: true)

    add(-1_799, "2027-01-05", "Netflix")
    travel_to Time.utc(2027, 2, 6, 18)
    assert_empty findings_in("2027-01")

    add(-1_799, "2027-02-05", "Netflix")
    travel_to Time.utc(2027, 3, 2, 18)
    finding = findings_in("2027-02").sole
    assert_equal [ "charged_again", "Netflix", 1_799, nil ], [ finding.kind, finding.name, finding.amount_in_cents, finding.answer ]

    check_in_for("2027-02").answer(kind: "charged_again", name: "Netflix", amount_in_cents: "1799", to_cancel: "false")

    assert_not findings_in("2027-02").sole.answer.to_cancel?

    add(-1_799, "2027-03-05", "Netflix")
    travel_to Time.utc(2027, 4, 2, 18)

    assert_empty findings_in("2027-03")
  end

  test "a name gets one finding, the first kind that fits" do
    history
    charge "Gym", 15_000, months: %w[ 2026-09 2026-10 2026-11 ], category: @pets
    add(-25_000, "2026-12-07", "Gym", @pets)

    assert_equal [ "price_increase" ], findings_in("2026-12").map(&:kind)

    @user.check_in_answers.create!(month: "2026-11-01", kind: "price_increase", name: "gym", amount_in_cents: 15_000, to_cancel: true, answered_on: "2026-12-02")

    assert_equal [ "charged_again" ], findings_in("2026-12").map(&:kind)
  end

  test "answering twice changes the one answer, and taking it back asks again" do
    history
    add(-48_600, "2026-12-07", "Vet", @pets)
    charge "Netflix", 1_549, months: %w[ 2026-09 2026-10 2026-11 ]
    add(-1_799, "2026-12-08", "Netflix")

    2.times { |time| check_in_for("2026-12").answer(kind: "price_increase", name: "netflix", amount_in_cents: 1_799, to_cancel: time.odd?) }

    assert_equal [ true ], @user.check_in_answers.map(&:to_cancel)

    check_in_for("2026-12").take_back(@user.check_in_answers.sole.id)

    assert_equal [ nil, nil ], findings_in("2026-12").map(&:answer)
  end

  test "an answer to a finding that is no longer there saves nothing" do
    charge "Netflix", 1_549, months: %w[ 2026-09 2026-10 2026-11 ]
    add(-1_799, "2026-12-07", "Netflix")

    check_in_for("2026-12").answer(kind: "price_increase", name: "netflix", amount_in_cents: 1_699, to_cancel: false)
    check_in_for("2026-12").answer(kind: "large_purchase", name: "netflix", amount_in_cents: 1_799, to_cancel: false)

    assert_empty @user.check_in_answers
  end

  test "a large purchase is never put on the cancel list" do
    history
    add(-48_600, "2026-12-07", "Vet", @pets)

    check_in_for("2026-12").answer(kind: "large_purchase", name: "vet", amount_in_cents: 48_600, to_cancel: true)

    assert_not @user.check_in_answers.sole.to_cancel?
  end

  test "another user's answer cannot be taken back" do
    theirs = users(:two).check_in_answers.create!(month: "2026-12-01", kind: "large_purchase", name: "vet", amount_in_cents: 1, answered_on: "2027-01-02")

    assert_raises(ActiveRecord::RecordNotFound) { check_in_for("2026-12").take_back(theirs.id) }
    assert CheckIn::Answer.exists?(theirs.id)
  end

  test "a charge on the cancel list is marked until a later answer lets it go" do
    charge "Netflix", 1_549, months: %w[ 2026-09 2026-10 2026-11 2026-12 ]
    @user.check_in_answers.create!(month: "2026-11-01", kind: "price_increase", name: "netflix", amount_in_cents: 1_549, to_cancel: true, answered_on: "2026-12-02")
    check_in = check_in_for("2026-12")

    assert check_in.to_cancel?(check_in.coming_up.sole)
  end

  test "shows the newest three without a category, and keeps the one just given a category among them" do
    rows = (1..5).map { |day| add(-100 * day, "2026-12-0#{day}", "Mystery #{day}") }
    add(-100, "2026-11-30", "Last month")

    assert_equal [ 5, [ "Mystery 5", "Mystery 4", "Mystery 3" ] ], [ check_in_for("2026-12").needing_category_count, check_in_for("2026-12").needing_category.map(&:name) ]

    rows[3].update!(category: @food)

    assert_equal [ "Mystery 5", "Mystery 4", "Mystery 3" ], check_in_for("2026-12").needing_category(keeping: rows[3].id).map(&:name)
    assert_equal [ "Mystery 5", "Mystery 3", "Mystery 2" ], check_in_for("2026-12").needing_category.map(&:name)
  end

  test "merging a typed copy and relinking the bank keep every answer" do
    travel_to Time.utc(2026, 12, 15, 18)
    access = connect_simplefin
    activate(access, report: netflix_report("2026-10-07", "2026-11-07", "2026-12-07"))
    travel_to Time.utc(2027, 1, 6, 18)
    sync_again(access, report: netflix_report("2026-10-07", "2026-11-07", "2026-12-07", "2027-01-05" => "-17.99"))
    typed = add(-1_799, "2027-01-05", "Netflix")
    travel_to Time.utc(2027, 2, 2, 18)
    check_in_for("2027-01").answer(kind: "price_increase", name: "netflix", amount_in_cents: 1_799, to_cancel: true)

    copy = @user.possible_duplicates.first
    assert_equal typed, copy.typed
    copy.merge

    assert findings_in("2027-01").sole.answer.to_cancel?

    savings = access.bank_accounts.find_by!(external_id: "Demo Savings")
    report = relinked_report(netflix_report("2026-10-07", "2026-11-07", "2026-12-07", "2027-01-05" => "-17.99"))
    sync_again(access, report:)
    perform_enqueued_jobs { savings.reload.carry_on_with_replacement }

    assert_equal "Relinked Demo Savings", savings.reload.external_id
    assert findings_in("2027-01").sole.answer.to_cancel?
  end

  private
    def check_in_for(month)
      CheckIn.new(@user, Period.month(month, today: Date.current))
    end

    def findings_in(month)
      check_in_for(month).findings
    end

    def add(cents, occurred_on, name, category = nil)
      @user.transactions.create!(name:, amount_in_cents: cents, occurred_on:, category:)
    end

    def charge(name, cents, months:, category: nil)
      months.each { |month| add(-cents, "#{month}-07", name, category) }
    end

    def history
      add(-100, "2026-10-01", "Coffee", @food)
      add(-100, "2026-11-01", "Coffee", @food)
    end

    def bank_account(name)
      access = @user.simplefin_access || @user.create_simplefin_access!(status: :active)
      access.bank_accounts.create!(external_id: name, name:, currency: "USD", status: :synced, starts_on: "2026-10-01")
    end

    def add_from_bank(account, cents, occurred_on, name)
      sync = @user.simplefin_access.syncs.create!(finished_at: Time.current)
      row = add(cents, occurred_on, name)
      account.bank_transactions.create!(simplefin_sync: sync, transaction_id: row.id, external_id: "#{name}#{occurred_on}",
        amount_in_cents: cents, occurred_on:, description: name, name_key: name.downcase)
    end

    def netflix_report(*dates, **amounts)
      report = simplefin_report
      report["accounts"].each { |account| account["transactions"] = [] }
      charges = dates.to_h { |date| [ date, "-15.49" ] }.merge(amounts.transform_keys(&:to_s))

      demo_account(report, "Demo Savings")["transactions"] = charges.map do |date, amount|
        posted = Time.utc(*date.split("-").map(&:to_i), 20).to_i
        { "id" => date, "posted" => posted, "transacted_at" => posted, "amount" => amount, "description" => "Netflix", "payee" => "Netflix" }
      end

      report
    end
end
