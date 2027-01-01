require "test_helper"

class CheckInsControllerTest < ActionDispatch::IntegrationTest
  setup do
    travel_to Time.utc(2027, 1, 2, 18)
    @user = users(:one)
    sign_in_as(@user)
    @user.transactions.destroy_all
    @food = categories(:food)
  end

  test "asks for a sign in" do
    delete session_url

    get check_in_url("2026-12")

    assert_redirected_to new_session_url
  end

  test "shows the same income, spent and net as the Overview's summary chart" do
    add 500_000, "2026-12-01", "Pay"
    add(-200_000, "2026-12-02", "Dinner", @food)
    add 10_000, "2026-12-04", "Dinner refund", @food
    add(-4_000, "2026-12-05", "Mystery")
    add(-70_000, "2027-01-01", "January")

    get root_url(chart: "summary", focus: "2026-12-01")
    column = css_select("[role=group][aria-label=Periods] a[aria-current=true]").sole

    assert_equal [ "$5,000.00", "$1,940.00", "+$3,060" ], %w[ income spent net ].map { |name| column["data-chart-#{name}-param"] }

    get check_in_url("2026-12")

    assert_response :success
    assert_select "h1", text: "December 2026 check-in"
    assert_select "title", text: "December 2026 check-in"
    assert_select "[data-field=net]", text: "+$3,060.00"
    assert_select "main p", text: "$5,000.00 came in and $1,940.00 went out. It takes two earlier months to know what's usual."
  end

  test "answers 404 for a month that is not over" do
    %w[ 2027-01 2027-05 banana ].each do |month|
      get check_in_url(month)

      assert_response :not_found, month
    end
  end

  test "links the finished months either side, and Transactions links a finished month to its check-in" do
    get check_in_url("2026-11")

    assert_select "nav[aria-label=Month] a[href='#{check_in_path("2026-10")}']", text: "‹ Oct"
    assert_select "nav[aria-label=Month] a[href='#{check_in_path("2026-12")}']", text: "Dec ›"
    assert_select "nav[aria-label=Breadcrumb] a[href='#{root_path}']", text: "Overview"

    get check_in_url("2026-12")

    assert_select "nav[aria-label=Month] a", count: 1

    get transactions_url(month: "2026-12")

    assert_select "a[href='#{check_in_path("2026-12")}']", text: "December check-in", minimum: 1

    get transactions_url

    assert_select "a[href^='/check-in/']", count: 0
  end

  test "compares each category with usual and names the one behind the difference" do
    pets = @user.categories.create!(name: "Pets")
    [ "2026-10", "2026-11" ].each do |month|
      add(-30_000, "#{month}-05", "Food", @food)
      add(-6_200, "#{month}-06", "Pets", pets)
    end
    add(-17_500, "2026-12-05", "Food", @food)
    add(-70_000, "2026-12-06", "Vet", pets)
    add(-1_000, "2026-12-07", "Mystery")

    get check_in_url("2026-12")

    assert_select "main p", text: /That's \$523 more than you usually spend, mostly Pets\./
    assert_select "section[aria-labelledby=against-usual-heading] li p", text: "$125 less"
    assert_select "section[aria-labelledby=against-usual-heading] li p", text: "$638 more"
    assert_select "section[aria-labelledby=against-usual-heading] li p", text: "No usual yet"
    assert_select "[data-field=usual-mark]", count: 2
    assert_select "section[aria-labelledby=against-usual-heading] > p", count: 0
  end

  test "cuts one bar short when it would flatten the rest, and says so" do
    bills = @user.categories.create!(name: "Bills")
    add(-240_000, "2026-12-01", "Rent", bills)
    add(-40_000, "2026-12-02", "Dinner", @food)

    get check_in_url("2026-12")

    widths = css_select("[data-field=bar]").map { |bar| JSON.parse(bar["data-style-declarations-value"])["width"] }

    assert_equal [ "max(3px, 100.0%)", "max(3px, 80.0%)" ], widths
    assert_select "section[aria-labelledby=against-usual-heading] > p", text: "The Bills bar is cut short so the rest are readable."
  end

  test "heads next month's charges as coming up and an older month's as expected" do
    [ "2026-09-01", "2026-10-01", "2026-11-01", "2026-12-01" ].each { |on| add(-210_000, on, "Rent") }

    get check_in_url("2026-12")

    assert_select "h2", text: "Coming up in January"
    assert_select "[data-field=coming-up-total]", text: "$2,100.00"

    get check_in_url("2026-11")

    assert_select "h2", text: "Expected in December"
    assert_select "section[aria-labelledby=coming-up-heading] li p", text: "Dec 1"
  end

  test "a January transaction changes nothing on December's page" do
    [ "2026-10-01", "2026-11-01", "2026-12-01" ].each { |on| add(-210_000, on, "Rent", @food) }
    get check_in_url("2026-12")
    before = css_select("main").to_s

    add(-210_000, "2027-01-01", "Rent", @food)
    add 500_000, "2027-01-02", "Pay"
    get check_in_url("2026-12")

    assert_equal before, css_select("main").to_s
  end

  test "says so when a month has nothing in it" do
    get check_in_url("2026-12")

    assert_response :success
    assert_select "main p", text: "Nothing came in or went out in December."
    assert_select "[data-field=net]", count: 0
    assert_select "main section", count: 0
  end

  test "names the accounts that have not sent the month and the possible duplicates, but no duplicates in the demo" do
    access = @user.create_simplefin_access!(status: :active)
    account = access.bank_accounts.create!(external_id: "card", name: "Apple Card", currency: "USD", status: :synced, starts_on: "2026-09-01")
    row = add(-1_000, "2026-12-03", "BANK ROW")
    account.bank_transactions.create!(simplefin_sync: access.syncs.create!(finished_at: Time.current), transaction_id: row.id, external_id: "row",
      amount_in_cents: -1_000, occurred_on: "2026-12-03", description: "BANK ROW", name_key: "bank row")
    add(-1_000, "2026-12-02", "Typed")

    get check_in_url("2026-12")

    assert_select "main p", text: /Apple Card\s+hasn't sent its\s+December transactions yet, so these numbers may change\./
    assert_select "main a[href='#{simplefin_review_path(show: "duplicates")}']", text: "1 possible duplicate may be counted twice"

    with_demo { get check_in_url("2026-12") }

    assert_select "main a", text: /possible duplicate/, count: 0
  end

  test "runs as many queries for many rows as for few" do
    seed = ->(name) do
      category = @user.categories.create!(name:)
      [ "2026-09", "2026-10", "2026-11", "2026-12" ].each { |month| add(-1_000, "#{month}-05", name, category) }
    end
    seed.("One")
    get check_in_url("2026-12")
    few = count_queries { get check_in_url("2026-12") }

    %w[ Two Three Four Five ].each(&seed)

    assert_equal few, count_queries { get check_in_url("2026-12") }
  end

  private
    def add(cents, occurred_on, name, category = nil)
      @user.transactions.create!(name:, amount_in_cents: cents, occurred_on:, category:)
    end
end
