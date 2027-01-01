require "test_helper"

class TaxFolderTest < ActiveSupport::TestCase
  setup do
    travel_to Time.utc(2027, 1, 2, 18)
    @user = users(:one)
    @user.transactions.destroy_all
    @donations = tax_labels(:donations)
    @medical = tax_labels(:medical)
    @side_work = tax_labels(:side_work)
    @health = @user.categories.create!(name: "Health")
  end

  test "keeps money out and money in apart, and counts excluded rows and transfers" do
    add(-26_388, "2026-05-01", "Design software").label_for_taxes(@side_work)
    add(432_000, "2026-06-01", "Client").label_for_taxes(@side_work)
    add(-7_500, "2026-11-03", "Animal Shelter").tap(&:exclude).label_for_taxes(@donations)
    moved = add(-10_000, "2026-11-04", "Food Bank")
    moved.categorize_as(category: nil, transfer: true)
    moved.label_for_taxes(@donations)
    add(-999, "2026-11-05", "Gone").tap { |row| row.label_for_taxes(@donations) }.discard
    add(-1_000, "2025-11-05", "Last year").label_for_taxes(@donations)
    add(-2_000, "2026-11-06", "Unlabelled")

    folder = folder_for(2026)

    assert_equal [ "Donations", "Medical", "Side work" ], folder.groups.map { |group| group.tax_label.name }
    assert_equal [ [ 17_500, 0, 2 ], [ 0, 0, 0 ], [ 26_388, 432_000, 2 ] ], folder.groups.map { |group| [ group.spent, group.money_in, group.count ] }
    assert_equal [ 43_888, 432_000, 4 ], [ folder.spent, folder.money_in, folder.count ]
    assert_equal [ "Food Bank", "Animal Shelter" ], folder.groups.first.transactions.map(&:name)
  end

  test "December 31 and January 1 are in different years" do
    add(-100, "2026-12-31", "Old").label_for_taxes(@medical)
    add(-200, "2027-01-01", "New").label_for_taxes(@medical)

    assert_equal [ 100, 200 ], [ folder_for(2026).spent, folder_for(2027).spent ]
  end

  test "opens last year until April ends, then this year" do
    { "2027-01-01" => 2026, "2027-02-01" => 2026, "2027-04-30" => 2026, "2027-05-01" => 2027, "2027-12-31" => 2027 }.each do |today, year|
      assert_equal year, TaxFolder.default_year(Date.iso8601(today)), today
    end
  end

  test "the latest finished month of a year is the one before this month, or December" do
    months = [ 2025, 2026, 2027 ].map { |year| folder_for(year).latest_finished_month(today: Date.current)&.first_day }
    assert_equal [ Date.new(2025, 12, 1), Date.new(2026, 12, 1), nil ], months
    assert_equal Date.new(2027, 2, 1), folder_for(2027).latest_finished_month(today: Date.new(2027, 3, 31)).first_day
  end

  test "suggests nothing to someone who never labelled anything" do
    add(-100, "2026-03-01", "CVS", @health).leave_out_of_taxes
    add(-100, "2026-03-02", "CVS", @health)
    add(-100, "2026-03-03", "Walgreens", @health)

    assert_empty suggested
  end

  test "suggests the label last given to the name, ignoring case, newest first" do
    add(-100, "2025-03-01", "Red Cross").label_for_taxes(@donations)
    add(-200, "2026-03-01", "RED CROSS")
    add(-300, "2026-04-01", "Red Cross")
    add(-400, "2027-01-01", "Red Cross")

    assert_equal [ [ -300, "Donations" ], [ -200, "Donations" ] ], suggested
  end

  test "a No on the newest row of a name stops its suggestions until a newer one is labelled" do
    add(-100, "2026-01-01", "Red Cross").label_for_taxes(@donations)
    add(-200, "2026-02-01", "Red Cross")
    add(-300, "2026-03-01", "Red Cross").leave_out_of_taxes

    assert_empty suggested

    add(-400, "2026-04-01", "Red Cross").label_for_taxes(@medical)

    assert_equal [ [ -200, "Medical" ] ], suggested
  end

  test "a name answered No is not suggested from its category" do
    add(-100, "2026-01-01", "Gym", @health).leave_out_of_taxes
    add(-100, "2026-01-02", "CVS", @health).label_for_taxes(@medical)
    add(-100, "2026-01-03", "Dentist", @health).label_for_taxes(@medical)
    add(-500, "2026-02-01", "Gym", @health)

    assert_empty suggested
  end

  test "suggests a category's most used label once two of its transactions have it" do
    add(-100, "2026-01-01", "CVS", @health).label_for_taxes(@medical)
    add(-500, "2026-02-01", "New Clinic", @health)

    assert_empty suggested

    add(-200, "2026-01-02", "Dentist", @health).label_for_taxes(@donations)

    assert_empty suggested

    add(-300, "2026-01-03", "Optician", @health).label_for_taxes(@medical)

    assert_equal [ [ -500, "Medical" ] ], suggested
  end

  test "suggests nothing from a category where Nos are as many as labels" do
    add(-100, "2026-01-01", "CVS", @health).label_for_taxes(@medical)
    add(-200, "2026-01-02", "Dentist", @health).label_for_taxes(@medical)
    add(-300, "2026-01-03", "Gym", @health).leave_out_of_taxes
    add(-400, "2026-01-04", "Smoothie", @health).leave_out_of_taxes
    add(-500, "2026-02-01", "New Clinic", @health)

    assert_empty suggested
  end

  test "suggests nothing from an income category" do
    income = categories(:income)
    add(100, "2026-01-01", "Client A", income).label_for_taxes(@side_work)
    add(200, "2026-01-02", "Client B", income).label_for_taxes(@side_work)
    add(500, "2026-02-01", "Paycheck", income)

    assert_empty suggested
  end

  test "leaves out transfers and rows already answered, and keeps to the month asked for" do
    add(-100, "2026-01-01", "Red Cross").label_for_taxes(@donations)
    add(-200, "2026-02-01", "Red Cross").categorize_as(category: nil, transfer: true)
    add(-300, "2026-03-01", "Red Cross")
    add(-400, "2026-12-01", "Red Cross")

    assert_equal [ [ -400, "Donations" ], [ -300, "Donations" ] ], suggested
    assert_equal [ [ -300, "Donations" ] ], suggested(in_month: Period.month("2026-03", today: Date.current))
  end

  test "never learns from another user's answers" do
    other = users(:two)
    other.transactions.create!(name: "Red Cross", amount_in_cents: -100, occurred_on: "2026-01-01").label_for_taxes(tax_labels(:medical_two))
    add(-300, "2026-03-01", "Red Cross")

    assert_empty suggested
  end

  test "asks the database the same questions however many rows there are" do
    add(-100, "2026-01-01", "CVS", @health).label_for_taxes(@medical)
    add(-200, "2026-01-02", "CVS", @health)
    few = count_queries { read(folder_for(2026)) }

    20.times do |index|
      add(-100, "2026-03-01", "Shop #{index}", @health).label_for_taxes(@medical)
      add(-200, "2026-03-02", "Shop #{index}", @health)
    end

    assert_equal few, count_queries { read(folder_for(2026)) }
  end

  private
    def folder_for(year)
      TaxFolder.new(User.find(@user.id), year)
    end

    def read(folder)
      folder.groups.flat_map(&:transactions).each(&:left_out_of_totals?)
      folder.suggestions.map { |suggestion| [ suggestion.transaction.name, suggestion.tax_label.name ] }
    end

    def suggested(in_month: nil)
      folder_for(2026).suggestions(in_month:).map { |suggestion| [ suggestion.transaction.amount_in_cents, suggestion.tax_label.name ] }
    end

    def add(cents, date, name, category = nil)
      @user.transactions.create!(amount_in_cents: cents, occurred_on: date, name:, category:)
    end
end
