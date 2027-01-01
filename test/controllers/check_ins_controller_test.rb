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

  test "lists what is worth a look in words, with buttons to answer" do
    pets = @user.categories.create!(name: "Pets")
    add(-100, "2026-09-15", "Coffee", @food)
    [ "2026-09-07", "2026-10-07", "2026-11-07" ].each { |on| add(-1_549, on, "Netflix") }
    add(-1_799, "2026-12-07", "Netflix")
    [ "2026-10-09", "2026-11-09", "2026-12-09" ].each { |on| add(-1_299, on, "Duolingo") }
    add(-48_600, "2026-12-11", "Paws & Co Vet", pets)

    get check_in_url("2026-12")

    section = "section[aria-labelledby=worth-a-look-heading]"
    assert_select "#{section} p", text: "Duolingo looks monthly"
    assert_select "#{section} p", text: "$12.99 three months in a row, starting in October."
    assert_select "#{section} p", text: "Netflix went up"
    assert_select "#{section} p", text: "$15.49 to $17.99, or $30.00 more a year."
    assert_select "#{section} p", text: "Paws & Co Vet was a big one"
    assert_select "#{section} p", text: "$486.00. You don't usually spend on Pets."
    assert_select "#{section} button", text: "Got it", count: 3
    assert_select "#{section} button", text: "I'll cancel", count: 2

    [ "2026-10", "2026-11" ].each { |month| add(-6_200, "#{month}-11", "Kibble", pets) }
    get check_in_url("2026-12")

    assert_select "#{section} p", text: "$486.00. Pets is usually about $62 a month."
  end

  test "lists the newest three without a category, and keeps the one just given a category" do
    rows = (1..4).map { |day| add(-100, "2026-12-0#{day}", "Mystery #{day}") }

    get check_in_url("2026-12")

    assert_select "[data-field=needing-category] p", text: "4 transactions need a category"
    assert_select "[data-field=needing-category] li [data-field=name], [data-field=needing-category] li p.font-medium", count: 3
    assert_select "[data-field=needing-category] a[href='#{transactions_path(q: "? @2026-12")}']", text: "Show all"

    patch transaction_categorization_url(rows[2]), params: { categorization: { category: "Food", transfer: "0" } },
      headers: { "HTTP_REFERER" => check_in_url("2026-12") }
    assert_redirected_to check_in_url("2026-12")
    follow_redirect!

    assert_select "[data-field=needing-category] p", text: "3 transactions need a category"
    assert_select "##{ActionView::RecordIdentifier.dom_id(rows[2])}"
    assert_select "##{ActionView::RecordIdentifier.dom_id(rows[0])}", count: 0
  end

  test "says everything has a category once it does" do
    add(-100, "2026-12-01", "Dinner", @food)

    get check_in_url("2026-12")

    assert_select "[data-field=needing-category] p", text: "Everything has a category"
    assert_select "[data-field=needing-category] a", count: 0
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

  test "offers up to three of the month's suggestions, and Undo for the one answered" do
    [ "Red Cross", "Food Bank", "Shelter", "Radio" ].each_with_index do |name, index|
      add(-100, "2026-11-01", name).label_for_taxes(tax_labels(:donations))
      add(-200 - index, "2026-12-#{index + 10}", name)
    end

    get check_in_url("2026-12")

    assert_select "[data-field=tax-suggestions] p", text: "Could these help at tax time?"
    assert_select "[data-field=tax-suggestions] li", count: 3
    assert_select "[data-field=tax-suggestions] button", text: "Add to Donations", count: 3

    newest = @user.transactions.find_by!(amount_in_cents: -203)
    patch transaction_tax_answer_url(newest), params: { tax_answer: { tax_label_id: "" } }, headers: { "HTTP_REFERER" => check_in_url("2026-12") }
    follow_redirect!

    assert_select "[data-controller=toast]", text: /Radio left out of taxes/
    assert_select "[data-field=tax-suggestions] li", count: 3

    @user.transactions.awaiting_tax_answer.each(&:leave_out_of_taxes)
    get check_in_url("2026-12")

    assert_select "[data-field=tax-suggestions] p", text: "Nothing left to check for taxes"
  end

  test "leaves taxes out for someone who has labelled nothing" do
    add(-100, "2026-12-01", "Red Cross")

    get check_in_url("2026-12")

    assert_select "[data-field=tax-suggestions]", count: 0
  end

  test "the wrapped-up page counts the year's tax folder" do
    add(-100, "2026-03-01", "Red Cross").label_for_taxes(tax_labels(:donations))
    add(-200, "2026-12-01", "CVS").label_for_taxes(tax_labels(:medical))
    post check_in_completion_url("2026-12")

    get check_in_url("2026-12")

    assert_select "li", text: "2 transactions in your 2026 tax folder"
    assert_select "a[href='#{tax_path(2026)}']", text: "See your tax folder"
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
