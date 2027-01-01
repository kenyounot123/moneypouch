require "test_helper"

class WelcomeControllerTest < ActionDispatch::IntegrationTest
  setup do
    sign_in_as(users(:one))
  end

  test "lists the latest kept rows in Recent" do
    travel_to Time.utc(2026, 10, 15) do
      users(:one).transactions.create!(name: "Old lunch", amount_in_cents: -1200, occurred_on: "2026-09-30")
      transactions(:paycheck).discard

      get root_url
    end

    assert_equal [ "Blue Bottle", "Old lunch" ], css_select("ul li p.font-medium").map(&:text)
  end

  test "Recent shows 7 rows, newest first, with rows needing a category ahead of newer categorized ones" do
    travel_to Time.utc(2026, 10, 15) do
      old = add("Old unsorted", "2026-03-02")
      older = add("Older unsorted", "2025-01-09")
      8.times { |day| add("Sorted #{day}", "2026-10-#{format("%02d", day + 2)}", categories(:food)) }

      get root_url

      assert_equal [ "Sorted 7", "Sorted 6", "Sorted 5", "Sorted 4", "Sorted 3", old.name, older.name ], recent_names
      assert_select "main ul li[id^=transaction_] button.category-field", 2
    end
  end

  test "when more than 7 rows need a category, Recent holds the newest and the count covers them all" do
    travel_to Time.utc(2026, 10, 15) do
      9.times { |day| add("Unsorted #{day}", "2026-09-#{format("%02d", day + 1)}") }

      get root_url

      assert_equal (2..8).to_a.reverse.map { |day| "Unsorted #{day}" }, recent_names
      assert_select "main a[href=?]", transactions_path(q: "?"), text: "9 need a category"
    end
  end

  test "the row just added keeps a place in Recent, however old it is dated" do
    travel_to Time.utc(2026, 10, 15) do
      9.times { |day| add("Unsorted #{day}", "2026-09-#{format("%02d", day + 1)}") }

      post transactions_url, params: { shorthand: "tea 3 2026-01-05", idempotency_key: "key-1" }, headers: { "HTTP_REFERER" => root_url }
      follow_redirect!

      assert_equal "tea", recent_names.last
      assert_equal 7, recent_names.size
    end
  end

  test "Coming up names the next three recurring charges with their usual day and a way to Trends" do
    travel_to Time.utc(2026, 10, 15) do
      { "Rent" => [ 1, -210_000 ], "Gym" => [ 3, -24_000 ], "Netflix" => [ 7, -1_500 ], "Phone" => [ 20, -8_000 ] }.each do |name, (day, cents)|
        [ 7, 8, 9 ].each { |month| users(:one).transactions.create!(name:, amount_in_cents: cents, occurred_on: Date.new(2026, month, day), category: categories(:food)) }
      end

      get root_url
    end

    assert_select "section", text: /Coming up/ do
      assert_select "h2", text: "Coming up"
      assert_select "a[href=?][data-turbo-frame=_top]", trends_path, text: "Show all"
      assert_equal [ "Phone", "Rent", "Gym" ], css_select("li p.w-28").map { |name| name.text.strip }
      assert_select "li", text: /Rent\s+Usually on the 1st\s+\$2,100\.00/
    end
  end

  test "Coming up is hidden without a recurring charge" do
    get root_url

    assert_select "h2", text: "Coming up", count: 0
  end

  test "an account SimpleFIN stopped sending is named once, calmly, with a way to Settings" do
    access = connect_simplefin
    activate(access)
    get root_url
    assert_select "main", text: /stopped syncing/, count: 0

    report = simplefin_report
    report["accounts"].delete(demo_account(report, "Demo Savings"))
    sync_again(access, report:)
    get root_url

    savings = access.bank_accounts.find_by!(external_id: "Demo Savings")
    assert_select "main p", text: /#{Regexp.escape savings.full_name} stopped syncing\./, count: 1
    assert_select "main p a[href=?]", settings_path, text: "See Settings"
    assert_select "main .text-danger", count: 0
  end

  test "stopping a missing account clears the notice" do
    access = connect_simplefin
    activate(access)
    report = simplefin_report
    report["accounts"].delete(demo_account(report, "Demo Savings"))
    sync_again(access, report:)
    access.bank_accounts.find_by!(external_id: "Demo Savings").skip

    get root_url

    assert_select "main", text: /stopped syncing/, count: 0
  end

  test "one stale report under an old id shows no notice, a day of them does" do
    travel_to Time.utc(2026, 10, 6, 18)
    access = activate(connect_simplefin)
    savings = access.bank_accounts.find_by!(external_id: "Demo Savings")
    travel 1.hour
    sync_again(access, report: relinked_report)
    perform_enqueued_jobs { savings.carry_on_with_replacement }
    travel 1.hour

    sync_again(access, report: simplefin_report)
    get root_url
    assert_select "main", text: /stopped syncing/, count: 0

    travel 1.day
    sync_again(access, report: simplefin_report)
    get root_url
    assert_select "main p", text: /#{Regexp.escape savings.full_name} stopped syncing\./, count: 1
  end

  test "a report with no accounts shows no notice" do
    access = activate(connect_simplefin)
    report = simplefin_report
    report["accounts"] = []

    sync_again(access, report:)
    get root_url

    assert_select "main", text: /stopped syncing/, count: 0
  end

  test "an empty Recent offers to type, import a file, or connect a bank, side by side once the list is hidden" do
    users(:one).transactions.each(&:discard)
    users(:one).hide_get_started

    get root_url

    assert_equal [ "No transactions yet.", "By hand", "From a file", "From your bank" ], css_select("main ul li").map { |row| row.at_css("p")&.text || row.text }
    assert_select "main ul li button[aria-haspopup=dialog][data-action='dialog-opener#open'][data-dialog-opener-id-param=palette]", text: /Add/
    assert_select "main ul li a[href=?][data-turbo-frame=_top]", new_import_path, text: "Import"
    assert_select "main ul li a[href=?][data-turbo-frame=_top]", new_simplefin_access_path, text: "Connect"
  end

  test "Get started lists what is left to do, ahead of Recent, with the steps already done checked" do
    get root_url

    assert_select "section#get_started h2", text: "Get started"
    assert_select "section#get_started", text: /2 of 3/
    assert_select "section#get_started form[action=?] button", get_started_path, text: "Hide"
    assert_select "section#get_started li", 3
    assert_select "section#get_started li:nth-child(1) .icon--check"
    assert_select "section#get_started li:nth-child(2) .icon--check"
    assert_select "section#get_started li:nth-child(3) .icon--check", count: 0
    assert_select "section#get_started li:nth-child(3)", text: /Bring in your history\s+Optional. Trends needs two full months./
    assert_select "section#get_started li a[href=?][data-turbo-frame=_top]", new_import_path, text: "Import a file"
    assert_select "section#get_started li a[href=?][data-turbo-frame=_top]", new_simplefin_access_path, text: "Connect a bank"
    assert_select "section#get_started a[href=?]", help_path, text: "Help"
    assert_operator css_select("main h2").index { |heading| heading.text == "Get started" }, :<, css_select("main h2").index { |heading| heading.text == "Recent" }
  end

  test "Get started asks for a first transaction and a category, and points to the palette" do
    users(:one).transactions.each(&:discard)

    get root_url

    assert_select "section#get_started", text: /0 of 3/
    assert_select "section#get_started li:nth-child(1)", text: /Name and amount, like coffee 4.50./
    assert_select "section#get_started li:nth-child(1) button[data-dialog-opener-id-param=palette]", text: /Add/
    assert_select "section#get_started li:nth-child(2)", text: /Choose Uncategorized on a transaction and type one. Next time, end the line with #food./
  end

  test "a done first step only reminds you of the shortcut" do
    get root_url

    assert_select "section#get_started li:nth-child(1)", text: /Press .+K on any page to add the next one./
    assert_select "section#get_started li:nth-child(1) button", count: 0
  end

  test "while Get started shows, an empty Recent is only a line and the ways in live in the list" do
    users(:one).transactions.each(&:discard)

    get root_url

    assert_equal [ "No transactions yet." ], css_select("main ul li").map { |row| row.text.strip }
    assert_select "main ul li button[data-dialog-opener-id-param=palette]", count: 0
  end

  test "a hidden list stays hidden" do
    users(:one).hide_get_started

    get root_url

    assert_select "section#get_started", count: 0
  end

  test "the list goes away by itself once every step is done" do
    users(:one).imports.create!(file: upload("history.csv", "Date,Item,Category,Amount\n2024-10-04,Trader Joe's,Groceries,42.10\n")).complete

    get root_url

    assert_select "section#get_started", count: 0
  end

  test "the demo's list cannot import or connect a bank" do
    with_demo do
      get root_url
    end

    assert_select "section#get_started li:nth-child(3)", text: /Not available in the demo/
    assert_select "section#get_started a[href=?]", new_import_path, count: 0
  end

  test "Recent with rows offers no ways to start" do
    get root_url

    assert_select "main ul li", text: /From a file/, count: 0
  end

  test "links Show all from the Recent heading to the full list" do
    get root_url

    assert_select "main a[href='#{transactions_path}'][data-turbo-frame=_top]", text: "Show all", count: 1
    assert_select "main a", text: /transactions since/, count: 0
  end

  test "shows the month's spending by category and day" do
    travel_to Time.utc(2026, 10, 15) do
      users(:one).transactions.create!(name: "Rent", amount_in_cents: -165_000, occurred_on: "2026-10-01")
      users(:one).transactions.create!(name: "Last month", amount_in_cents: -1_000, occurred_on: "2026-09-02")

      get root_url
    end

    assert_select "p", text: "Spent in October"
    assert_select "p", text: "$1,655.50"
    assert_select "p", text: "Day 15 of 31"
    assert_select "[role=meter][aria-label='Days gone'][aria-valuenow='15'][aria-valuemax='31'] > .bg-data", 15
    assert_select "p", text: "Oct 1–31"
    assert_select "p", text: "Food"
    assert_select "p", text: "Uncategorized"
    assert_select "[data-field=category-bar].bg-highlight", 0
  end

  test "shows the year by month" do
    travel_to Time.utc(2026, 10, 15) do
      get root_url(period: "year")
    end

    assert_select "p", text: "Spent in 2026"
    assert_select "[data-chart-heading-param='Spent in October'][data-chart-spent-param='$5.50'][data-active]"
    assert_select "p[data-chart-target=heading]", text: "Spent in October"
    assert_select "p[data-chart-target=spent]", text: "$5.50"
  end

  test "falls back to the month for an unknown period" do
    travel_to Time.utc(2026, 10, 15) do
      get root_url(period: "decade")
    end

    assert_select "p", text: "Spent in October"
  end

  test "says nothing was spent when the week has no spending" do
    travel_to Time.utc(2026, 10, 15) do
      get root_url(period: "week")
    end

    assert_select "p", text: "Spent this week"
    assert_select "p", text: "Nothing spent this week."
  end

  test "links each period and marks the current one" do
    get root_url(period: "week")

    assert_select "turbo-frame#spending[data-turbo-action=advance] nav[aria-label=Period] a", count: 3
    assert_select "nav[aria-label=Period] a[href='#{root_path(period: "year")}']", text: "Year"
    assert_select "nav[aria-label=Period] a[aria-current=true]", text: "Week", count: 1
  end

  test "draws the spending chart by default with a readout on each column up to today" do
    travel_to Time.utc(2026, 10, 15) do
      get root_url
    end

    assert_select "nav[aria-label=Chart] a[aria-current=true]", text: "Spending", count: 1
    assert_select "nav[aria-label=Chart] a[href='#{root_path(period: "month", chart: "summary")}']", text: "Summary"
    assert_select "[data-chart-heading-param='Spent on Oct 1'][data-chart-spent-param='$5.50'] .bg-data-soft"
    assert_select "[data-chart-heading-param='Spent today'][data-active]"
    assert_select "[data-chart-target=column]", count: 15
    assert_select "p[data-chart-target=heading]", text: "Spent today"
    assert_select "p[data-chart-target=spent]", text: "$0.00"
    assert_select "[data-chart-target=income]", count: 0
    assert_equal [ "$0", "$2", "$4", "$6" ], css_select("[data-field=tick]").map { |tick| tick.text.strip }
    assert_select "[data-field=caption]", text: "Oct 1"
    assert_select "[data-field=caption]", text: "Oct 29"
    assert_select "[data-field=caption]", text: "Oct 2", count: 0
  end

  test "labels every column when the period has twelve or fewer" do
    travel_to Time.utc(2026, 10, 15) do
      get root_url(period: "week")
    end

    assert_select "[data-field=caption]", count: 7
    assert_select "[data-field=caption]", text: "Oct 12"
  end

  test "keeps the chart across periods and the period across charts" do
    get root_url(period: "week", chart: "summary")

    assert_select "nav[aria-label=Period] a[href='#{root_path(period: "year", chart: "summary")}']", text: "Year"
    assert_select "nav[aria-label=Chart] a[href='#{root_path(period: "week")}']", text: "Spending"
    assert_select "nav[aria-label=Chart] a[aria-current=true]", text: "Summary"
  end

  test "falls back to the spending chart for an unknown chart" do
    get root_url(chart: "pie")

    assert_select "nav[aria-label=Chart] a[aria-current=true]", text: "Spending"
    assert_select "[data-chart-heading-param='Spent today']"
  end

  test "summarizes the last six months, each linking to its focus" do
    travel_to Time.utc(2026, 10, 15) do
      users(:one).transactions.create!(name: "Rent", amount_in_cents: -250_000, occurred_on: "2026-09-02")
      users(:one).transactions.create!(name: "Payroll", amount_in_cents: 789_000, occurred_on: "2026-09-01")
      users(:one).transactions.create!(name: "Repairs", amount_in_cents: -50_000, occurred_on: "2026-08-09")

      get root_url(period: "month", chart: "summary")
    end

    assert_select "a[href='#{root_path(period: "month", chart: "summary", focus: "2026-05-01")}']"
    assert_select "a[href='#{root_path(period: "month", chart: "summary", focus: "2026-10-01")}']"
    assert_select "a[href='#{root_path(period: "month", chart: "summary", focus: "2026-09-01")}'][aria-label='Sep · income $7,890 · spent $2,500']" do
      assert_select "span", text: "Sep"
      assert_select ".bg-income"
      assert_select ".bg-data"
    end
    assert_select "a[href*='focus=2026-09-01'][data-chart-heading-param='September'][data-chart-income-param='$7,890.00'][data-chart-spent-param='$2,500.00'][data-chart-net-param='+$5,390']"
    assert_select "a[href*='focus=2026-10-01'][aria-label^='Oct · income'][data-active]"
    assert_select "p[data-chart-target=heading]", text: "October (present)"
    assert_select "[data-chart-target=income]", text: "$2,000.00"
    assert_select "[data-chart-target=spent]", text: "$5.50"
    assert_select "[data-chart-target=net]", text: "+$1,995"
    assert_select "a[href*='focus=2026-10-01'] span", text: "present"
    assert_select "a[href*='focus=2026-09-01'] span", text: "present", count: 0
    assert_select "a[href*='focus=2026-08-01'][data-chart-heading-param='August'][data-chart-income-param='$0.00'][data-chart-spent-param='$500.00'][data-chart-net-param='']"
    assert_select "[role=group][aria-label=Periods] > a[aria-current]", count: 0
    assert_select "a [data-dimmed]", count: 0
    assert_select "main h3", count: 0
  end

  test "summarizes the last six weeks, each linking to its focus" do
    travel_to Time.utc(2026, 10, 15) do
      users(:one).transactions.create!(name: "Rent", amount_in_cents: -250_000, occurred_on: "2026-10-05")
      users(:one).transactions.create!(name: "Payroll", amount_in_cents: 789_000, occurred_on: "2026-10-11")

      get root_url(period: "week", chart: "summary")
    end

    assert_select "a[href='#{root_path(period: "week", chart: "summary", focus: "2026-09-07")}']", text: /Sep 7/
    assert_select "a[href='#{root_path(period: "week", chart: "summary", focus: "2026-10-12")}'][aria-label='Oct 12 · income $0 · spent $0']"
    assert_select "a[href='#{root_path(period: "week", chart: "summary", focus: "2026-10-05")}'][aria-label='Oct 5 · income $7,890 · spent $2,500']" do
      assert_select "span", text: "Oct 5"
    end
    assert_select "a[href*='focus=2026-10-05'][data-chart-heading-param='Oct 5–11'][data-chart-spent-param='$2,500.00']"
    assert_select "a[href*='month=']", count: 0
    assert_select "a[href*='focus=2026-09-01']", count: 0
    assert_select "[role=group][aria-label=Periods] > a", count: 6
  end

  test "summarizes the last six years, each linking to its focus" do
    travel_to Time.utc(2026, 10, 15) do
      users(:one).transactions.create!(name: "Rent", amount_in_cents: -250_000, occurred_on: "2024-09-02")
      users(:one).transactions.create!(name: "Payroll", amount_in_cents: 789_000, occurred_on: "2024-03-01")

      get root_url(period: "year", chart: "summary")
    end

    assert_select "a[href='#{root_path(period: "year", chart: "summary", focus: "2021-01-01")}']", text: /2021/
    assert_select "a[href='#{root_path(period: "year", chart: "summary", focus: "2026-01-01")}'][aria-label='2026 · income $2,000 · spent $6']"
    assert_select "a[href='#{root_path(period: "year", chart: "summary", focus: "2024-01-01")}'][aria-label='2024 · income $7,890 · spent $2,500']" do
      assert_select "span", text: "2024"
    end
    assert_select "a[href*='focus=2024-01-01'][data-chart-heading-param='2024']"
    assert_select "a[href*='focus=2020-01-01']", count: 0
  end

  test "focuses one month under the chart with its sources and categories" do
    travel_to Time.utc(2026, 10, 15) do
      users(:one).transactions.create!(name: "Payroll", amount_in_cents: 789_000, occurred_on: "2026-09-01")
      users(:one).transactions.create!(name: "Bonus", amount_in_cents: 100_000, occurred_on: "2026-09-02")
      users(:one).transactions.create!(name: "Interest", amount_in_cents: 1_288, occurred_on: "2026-09-03")
      users(:one).transactions.create!(name: "Rent", amount_in_cents: -165_000, occurred_on: "2026-09-04")
      users(:one).transactions.create!(name: "Soda", amount_in_cents: -250, occurred_on: "2026-09-05", category: categories(:food))

      get root_url(chart: "summary", focus: "2026-09-01")
    end

    unfocused = root_path(period: "month", chart: "summary")
    assert_select "a[href='#{unfocused}'][aria-current=true][aria-label='Sep · income $8,903 · spent $1,653'].bg-level-3" do
      assert_select "span", text: "Sep"
      assert_select "[data-dimmed]", count: 0
    end
    assert_select "a[aria-current=true][data-active]"
    assert_select "[role=group][aria-label=Periods] > a[aria-current]", count: 1
    assert_select "a[href*='focus=2026-08-01'] [data-dimmed]"
    assert_select "a[href*='focus=2026-08-01'] span", text: "Aug"
    assert_select "p[data-chart-target=heading]", text: "September"
    assert_select "[data-chart-target=income]", text: "$8,902.88"
    assert_select "[data-chart-target=spent]", text: "$1,652.50"
    assert_select "[data-chart-target=net]", text: "+$7,250"
    assert_select "h3", text: "September"
    assert_select "p", text: "Income"
    assert_select "p", text: "$8,902.88"
    assert_select "p", text: "Spent"
    assert_select "p", text: "$1,652.50"
    assert_select "span", text: "Payroll"
    assert_select "span", text: "$7,890.00"
    assert_select "span", text: "Bonus"
    assert_select "span", text: "1 more"
    assert_select "span", text: "$12.88"
    assert_select "span", text: "Uncategorized"
    assert_select "span", text: "Food"
    assert_select "[data-field=flow-bar][data-style-declarations-value*='\"width\":\"100.0%']", count: 1
    assert_select "[data-field=flow-bar][data-style-declarations-value*='\"width\":\"18.6%']", count: 1
    assert_select "p", text: "Nothing came in.", count: 0
    assert_select "p", text: "Nothing spent.", count: 0
  end

  test "focuses a week and a year by their own names" do
    travel_to Time.utc(2026, 10, 15) do
      users(:one).transactions.create!(name: "Rent", amount_in_cents: -250_000, occurred_on: "2026-10-06")

      get root_url(period: "week", chart: "summary", focus: "2026-10-05")
      assert_select "h3", text: "Oct 5–11"
      assert_select "p", text: "$2,500.00"
      assert_select "span", text: "Uncategorized"
      assert_select "p", text: "Income", count: 0

      get root_url(period: "year", chart: "summary", focus: "2025-01-01")
      assert_select "h3", text: "2025"
      assert_select "p", text: "Nothing spent."
    end
  end

  test "says nothing was spent in an empty focused period" do
    travel_to Time.utc(2026, 10, 15) do
      get root_url(chart: "summary", focus: "2026-03-01")
    end

    assert_select "h3", text: "March"
    assert_select "p[data-chart-target=heading]", text: "March"
    assert_select "[data-chart-target=column][data-active]", count: 0
    assert_select "p", text: "Nothing spent."
    assert_select "p", text: "Nothing came in.", count: 0
    assert_select "p", text: "Income", count: 0
    assert_select "p", text: "Spent", count: 0
  end

  test "keeps the categories of a focused period whose refunds outweigh its spending" do
    travel_to Time.utc(2026, 10, 15) do
      users(:one).transactions.create!(name: "Soda", amount_in_cents: -2_500, occurred_on: "2026-06-03", category: categories(:food))
      users(:one).transactions.create!(name: "Rent back", amount_in_cents: 10_000, occurred_on: "2026-06-04", category: categories(:food))
      users(:one).transactions.create!(name: "Cab", amount_in_cents: -1_200, occurred_on: "2026-06-05")

      get root_url(chart: "summary", focus: "2026-06-01")
    end

    assert_select "p", text: "Spent"
    assert_select "p", text: "−$63.00"
    assert_select "span", text: "Uncategorized"
    assert_select "span", text: "$12.00"
    assert_select "p", text: "Nothing spent.", count: 0
  end

  test "clamps a future focus to the current period" do
    travel_to Time.utc(2026, 10, 15) do
      get root_url(chart: "summary", focus: "2030-01-01")
    end

    assert_select "h3", text: "October"
    assert_select "a[aria-current=true][aria-label^='Oct ·']"
  end

  test "ignores a focus outside the summary chart" do
    get root_url(focus: "2026-09-01")

    assert_select "main h3", count: 0
    assert_select "p[data-chart-target=heading]", text: /\ASpent /
  end

  test "keeps the period after an add" do
    post transactions_url, params: { shorthand: "tea 3", idempotency_key: "key-1" }, headers: { "HTTP_REFERER" => root_url(period: "week") }

    assert_redirected_to root_url(period: "week")
  end

  test "opens the transactions list outside the frame" do
    get root_url

    assert_select "a[href='#{transactions_path}'][data-turbo-frame=_top]"
  end

  test "subscribes to the user's transaction refreshes" do
    get root_url

    assert_select "turbo-cable-stream-source[signed-stream-name=?]", Turbo::StreamsChannel.signed_stream_name([ users(:one), :transactions ])
  end

  test "marks Overview as the current sidebar page" do
    get root_url

    assert_select "aside a[aria-current=page]", text: "Overview", count: 1
  end

  test "offers the sidebar on phones as a sheet with the same links" do
    get root_url

    assert_select "header button[aria-label='Show sidebar']"
    assert_select "dialog[aria-label=Sidebar] a", text: /\A(Overview|Transactions|Categories|Trends|Import|Settings)\z/, count: 6
    assert_select "dialog[aria-label=Sidebar] a[aria-current=page]", text: "Overview", count: 1
  end

  test "renders the sidebar collapsed when the cookie says so" do
    cookies[:sidebar] = "collapsed"

    get root_url

    assert_select "html[data-sidebar=collapsed]"
    assert_select "button[aria-label='Toggle sidebar'][aria-expanded=false][aria-controls=sidebar]"
  end

  test "renders the sidebar expanded without the cookie" do
    get root_url

    assert_select "html[data-sidebar=expanded]"
    assert_select "button[aria-label='Toggle sidebar'][aria-expanded=true]"
  end

  test "renders the sidebar expanded for an unknown cookie value" do
    cookies[:sidebar] = "wide"

    get root_url

    assert_select "html[data-sidebar=expanded]"
  end

  test "names the sidebar shortcut for the browser's platform" do
    get root_url

    assert_select "button[aria-label='Toggle sidebar'][title=?]", "Toggle sidebar (Ctrl B)"

    get root_url, headers: { "HTTP_USER_AGENT" => "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) Chrome/130.0" }

    assert_select "button[aria-label='Toggle sidebar'][title=?]", "Toggle sidebar (⌘B)"
  end

  test "marks the added row, shows the toast, and empties the field" do
    post transactions_url, params: { shorthand: "tea 3", idempotency_key: "key-1" }, headers: { "HTTP_REFERER" => root_url }
    follow_redirect!

    added = Transaction.order(:id).last
    assert_select "##{ActionView::RecordIdentifier.dom_id(added)} .bg-highlight"
    assert_select "#toast_transaction_#{added.id}", text: /Added\s+tea\s+\$3.00\s+Undo\s+Ctrl Z/
    assert_select "input[name=shorthand][value='']"
  end

  test "names the Mac shortcut for a Mac browser" do
    post transactions_url, params: { shorthand: "tea 3", idempotency_key: "key-1" }
    get root_url, headers: { "HTTP_USER_AGENT" => "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) Chrome/130.0" }

    assert_select "[data-palette-target=undo]", text: /⌘Z/
  end

  test "puts an undone shorthand back in the field" do
    delete transaction_url(transactions(:coffee)), headers: { "HTTP_REFERER" => root_url }
    follow_redirect!

    assert_select "input[name=shorthand][value=?]", "Blue Bottle 5.50"
    assert_select "turbo-frame#voucher [data-shorthand=?]", "Blue Bottle 5.50", text: /ok · \$5.50/
  end

  test "an edited row does not put its old shorthand back in the field" do
    row = transactions(:coffee)
    patch transaction_url(row), params: { transaction: { name: "Philz", amount: "6.25", occurred_on: "2026-10-02", note: "" } }
    delete transaction_url(row), headers: { "HTTP_REFERER" => root_url }
    follow_redirect!

    assert_select "input[name=shorthand][value='']"
    assert_select "input[name=shorthand][value=?]", "Blue Bottle 5.50", count: 0
  end

  test "gives the bar the user's category names in name order" do
    users(:one).categories.create!(name: "groceries")
    users(:one).categories.create!(name: "Bills")
    users(:two).categories.create!(name: "Secret")

    get root_url

    assert_select "[data-composer-categories-value=?]", '["Bills","Food","groceries","Income"]'
  end

  test "brings up last month above the spending frame, with the net and what is left" do
    travel_to Time.utc(2027, 1, 2, 18) do
      history "2026-10", "2026-11"
      add "Couch", "2026-12-05", categories(:food), cents: -20_000
      add "Pay", "2026-12-01", categories(:income), cents: 174_276

      get root_url
    end

    assert_select "main > section[aria-labelledby=check-in-heading]" do
      assert_select "h2", text: "December is ready to look back on"
      assert_select "p", text: "Your net was +$1,542.76. 1 thing worth a look."
      assert_select "a[href=?]", check_in_path("2026-12"), text: "Look at December"
      assert_select ".bg-highlight", count: 0
    end
    assert_select "turbo-frame#spending section[aria-labelledby=check-in-heading]", count: 0
  end

  test "the card offers to pick up once something is answered, and goes once the month is done" do
    travel_to Time.utc(2027, 1, 2, 18) do
      history "2026-10", "2026-11"
      add "Couch", "2026-12-05", categories(:food), cents: -20_000
      check_in = CheckIn.new(users(:one), Period.month("2026-12", today: Date.current))
      check_in.answer(kind: "large_purchase", name: "couch", amount_in_cents: 20_000, to_cancel: false)

      get root_url
      assert_select "section[aria-labelledby=check-in-heading] p", text: /Nothing left to look at\./
      assert_select "section[aria-labelledby=check-in-heading] a", text: "Pick up where you left off"

      check_in.finish
      get root_url
    end

    assert_select "section[aria-labelledby=check-in-heading]", count: 0
  end

  test "switching the period leaves the card out of the response" do
    travel_to Time.utc(2027, 1, 2, 18) do
      history "2026-10", "2026-11", "2026-12"

      get root_url(period: "week"), headers: { "Turbo-Frame" => "spending" }
    end

    assert_select "turbo-frame#spending"
    assert_select "section[aria-labelledby=check-in-heading]", count: 0
  end

  test "the card names an account that has not sent the month" do
    travel_to Time.utc(2027, 1, 2, 18) do
      history "2026-10", "2026-11", "2026-12"
      access = users(:one).create_simplefin_access!(status: :active)
      access.bank_accounts.create!(external_id: "card", name: "Apple Card", currency: "USD", status: :synced, starts_on: "2026-09-01")

      get root_url
    end

    assert_select "section[aria-labelledby=check-in-heading] p", text: /Apple Card\s+hasn't sent its\s+December transactions yet/
  end

  test "one full month of history brings no card" do
    travel_to Time.utc(2027, 1, 2, 18) do
      users(:one).transactions.destroy_all
      history "2026-12"

      get root_url
    end

    assert_select "section[aria-labelledby=check-in-heading]", count: 0
  end

  test "a new account sees Get started and no card" do
    users(:one).transactions.destroy_all

    get root_url

    assert_select "section#get_started"
    assert_select "section[aria-labelledby=check-in-heading]", count: 0
  end

  test "the card runs as many queries for many rows as for few" do
    travel_to Time.utc(2027, 1, 2, 18) do
      seed = ->(name) do
        category = users(:one).categories.create!(name:)
        [ "2026-09", "2026-10", "2026-11", "2026-12" ].each { |month| add name, "#{month}-05", category }
      end
      seed.("One")
      get root_url
      few = count_queries { get root_url }

      %w[ Two Three Four Five ].each(&seed)

      assert_equal few, count_queries { get root_url }
      assert_select "section[aria-labelledby=check-in-heading]"
    end
  end

  private
    def history(*months)
      months.each { |month| add "Coffee", "#{month}-10", categories(:food) }
    end

    def add(name, occurred_on, category = nil, cents: -100)
      users(:one).transactions.create!(name:, amount_in_cents: cents, occurred_on:, category:)
    end

    def recent_names
      css_select("main ul li[id^=transaction_] p.font-medium").map { |name| name.text.strip }
    end
end
