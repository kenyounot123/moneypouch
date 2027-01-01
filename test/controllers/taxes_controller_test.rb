require "test_helper"

class TaxesControllerTest < ActionDispatch::IntegrationTest
  setup do
    travel_to Time.utc(2027, 1, 2, 18)
    @user = users(:one)
    sign_in_as(@user)
    @user.transactions.destroy_all
    @donations = tax_labels(:donations)
    @side_work = tax_labels(:side_work)
  end

  test "asks for a sign in" do
    delete session_url

    get tax_url(2026)

    assert_redirected_to new_session_url
  end

  test "opens last year until April ends, then this year" do
    travel_to Time.utc(2027, 2, 1, 18)
    sign_in_as(@user)
    get taxes_url
    assert_redirected_to tax_url(2026)

    travel_to Time.utc(2027, 5, 1, 18)
    sign_in_as(@user)
    get taxes_url
    assert_redirected_to tax_url(2027)
  end

  test "takes the year from the address alone" do
    get tax_url(2026, tax_year: "2025")
    assert_select "h1", text: "2026 taxes"

    get tax_url(2026, tax_year: [ "2025" ])
    assert_select "h1", text: "2026 taxes"
  end

  test "answers 404 for a future year and for anything but four digits" do
    %w[ 2028 26 20260 abcd ].each do |year|
      get "/taxes/#{year}"

      assert_response :not_found, year
    end
  end

  test "links the years on each side, stopping at this year" do
    get tax_url(2026)

    assert_select "h1", text: "2026 taxes"
    assert_select "nav[aria-label=Year] a[href='#{tax_path(2025)}']", text: "‹ 2025"
    assert_select "nav[aria-label=Year] a[href='#{tax_path(2027)}']", text: "2027 ›"
    assert_select "aside nav a[aria-current=page]", text: "Taxes"

    get tax_url(2027)

    assert_select "nav[aria-label=Year] a", count: 1
  end

  test "shows totals that equal the rows under each label, with money in apart" do
    add(-26_388, "2026-05-01", "Design software").label_for_taxes(@side_work)
    add(432_000, "2026-06-01", "Client").label_for_taxes(@side_work)
    add(-7_500, "2026-11-03", "Animal Shelter").tap(&:exclude).label_for_taxes(@donations)
    moved = add(-10_000, "2026-11-04", "Food Bank")
    moved.categorize_as(category: nil, transfer: true)
    moved.label_for_taxes(@donations)

    get tax_url(2026)

    assert_select "[data-field=total]", text: "$438.88"
    assert_select "main > div > div > div > [data-field=money-in]", text: "$4,320.00 came in"
    assert_select "##{dom_id(@side_work, :folder)} [data-field=spent]", text: "$263.88"
    assert_select "##{dom_id(@side_work, :folder)} [data-field=money-in]", text: "$4,320.00 came in"
    assert_select "##{dom_id(@donations, :rows)} li", count: 2
    assert_select "##{dom_id(@donations, :rows)} li", text: /Animal Shelter.*Excluded.*\$75\.00/m
    assert_select "##{dom_id(@donations, :folder)} [data-field=spent]", text: "$175.00"
    assert_select "main p", text: "4 transactions"
    assert_select "main a[href='#{edit_transaction_path(moved)}'][data-turbo-frame=sheet]"
    assert_no_match "$4,056.12", response.body
  end

  test "counts the receipts, says how many each label is missing, and offers each row what it can do" do
    shelter, food, radio = [ "Animal Shelter", "Food Bank", "Public Radio" ].map { |name| add(-5_000, "2026-03-01", name).tap { |row| row.label_for_taxes(@donations) } }
    software = add(-2_000, "2026-04-01", "Design software").tap { |row| row.label_for_taxes(@side_work) }
    give_receipt(shelter)
    give_receipt(software, JPEG)

    get tax_url(2026)

    assert_select "#receipts_count", text: "Receipts 2 of 4"
    assert_select "##{dom_id(@donations, :missing_receipts)}", text: /· 2 receipts missing/
    assert_select "##{dom_id(@side_work, :missing_receipts)}", text: /\A\s*\z/
    assert_select "##{dom_id(shelter)} a[href=?][target=_blank][aria-label=?]", transaction_receipt_path(shelter), "Receipt for Animal Shelter", text: "Receipt"
    assert_select "##{dom_id(shelter)} input[type=file]", count: 0
    [ food, radio ].each do |row|
      assert_select "##{dom_id(row)} form[action=?][data-sheet-stays] input[type=file][accept=?]",
        transaction_receipt_path(row), "image/jpeg,image/png,image/webp,application/pdf"
    end

    food.update!(discarded_at: Time.current)
    get tax_url(2026)

    assert_select "#receipts_count", text: "Receipts 2 of 3"
    assert_select "##{dom_id(@donations, :missing_receipts)}", text: /· 1 receipt missing/
  end

  test "runs as many queries for many rows as for few" do
    first = add(-100, "2026-01-01", "Red Cross")
    first.label_for_taxes(@donations)
    give_receipt(first)
    add(-200, "2026-01-02", "Red Cross")
    get tax_url(2026)
    few = count_queries { get tax_url(2026) }

    20.times do |index|
      labelled = add(-100, "2026-03-01", "Shop #{index}")
      labelled.label_for_taxes(@side_work)
      give_receipt(labelled)
      add(-200, "2026-03-02", "Shop #{index}")
    end

    assert_equal few, count_queries { get tax_url(2026) }
  end

  test "explains the folder button while nothing is labelled" do
    get tax_url(2026)

    assert_select "main p", text: "Nothing is labelled for 2026 yet."
    assert_select "main a[href='#{transactions_path}']", text: "Go to Transactions"
    assert_select "main a[href='#{settings_path(anchor: "tax_labels")}']", text: "Edit labels"
    assert_select "#might-belong-heading", count: 0
  end

  test "shows ten suggestions and how many more, then adds one and offers Undo" do
    add(-100, "2025-01-01", "Red Cross").label_for_taxes(@donations)
    12.times { |index| add(-200 - index, "2026-03-#{index + 10}", "Red Cross") }

    get tax_url(2026)

    assert_select "section[aria-labelledby=might-belong-heading] li", count: 10
    assert_select "section[aria-labelledby=might-belong-heading] p", text: "2 more after these"
    assert_select "section[aria-labelledby=might-belong-heading] button", text: "Add to Donations", count: 10

    newest = @user.transactions.find_by!(amount_in_cents: -211)
    patch transaction_tax_answer_url(newest), params: { tax_answer: { tax_label_id: @donations.id } }, headers: { "HTTP_REFERER" => tax_url(2026) }
    follow_redirect!

    assert_select "[data-controller=toast]", text: /Red Cross added to Donations/
    assert_select "[data-controller=toast] form[action='#{transaction_tax_answer_path(newest)}'] input[name=_method][value=delete]"
    assert_select "##{dom_id(@donations, :rows)} li", count: 1

    delete transaction_tax_answer_url(newest), headers: { "HTTP_REFERER" => tax_url(2026) }
    follow_redirect!

    assert_select "[data-controller=toast]", count: 0
    assert_select "section[aria-labelledby=might-belong-heading] p", text: "2 more after these"
  end

  test "offers no Undo when a row that already had an answer changes" do
    row = add(-100, "2026-01-01", "Red Cross")
    row.label_for_taxes(@donations)

    patch transaction_tax_answer_url(row), params: { tax_answer: { tax_label_id: tax_labels(:medical).id } }, headers: { "HTTP_REFERER" => tax_url(2026) }
    follow_redirect!

    assert_select "[data-controller=toast]", count: 0
  end

  test "names the bank account that has not sent the year's latest finished month" do
    activate(connect_simplefin)

    get tax_url(2026)

    assert_select "main p", text: "SimpleFIN Savings and SimpleFIN Checking haven't sent their December transactions yet, so these numbers may change."

    get tax_url(2027)

    assert_select "main p", text: /transactions yet/, count: 0
  end

  test "links the possible duplicates of the year's latest finished month, but not in the demo" do
    access = @user.create_simplefin_access!(status: :active)
    account = access.bank_accounts.create!(external_id: "checking", name: "Checking", currency: "USD")
    row = add(-4_200, "2026-12-03", "BANK ROW")
    account.bank_transactions.create!(simplefin_sync: access.syncs.create!(finished_at: Time.current), transaction_id: row.id,
      external_id: "row", amount_in_cents: -4_200, occurred_on: row.occurred_on, description: "BANK ROW", name_key: "bank row")
    add(-4_200, "2026-12-02", "Typed row")

    get tax_url(2026)

    assert_select "main a", text: "1 possible duplicate may be counted twice"

    with_demo do
      get tax_url(2026)
    end

    assert_select "main a", text: /possible duplicate/, count: 0
  end

  test "works in the demo without the duplicates link" do
    add(-100, "2026-01-01", "Red Cross").label_for_taxes(@donations)

    with_demo do
      get tax_url(2026)
    end

    assert_response :success
    assert_select "[data-field=total]", text: "$1.00"
  end

  test "never shows another user's rows" do
    users(:two).transactions.create!(name: "Private", amount_in_cents: -100, occurred_on: "2026-01-01").label_for_taxes(tax_labels(:medical_two))

    get tax_url(2026)

    assert_select "main", text: /Private/, count: 0
  end

  test "offers the download and says what is in it and what is missing" do
    give_receipt add(-100, "2026-01-01", "Red Cross").tap { |row| row.label_for_taxes(@donations) }
    add(-200, "2026-01-02", "Food Bank").label_for_taxes(@donations)

    get tax_url(2026)

    assert_select "button[data-dialog-opener-id-param=tax_folder_download]:not([disabled])", text: "Get my tax folder"
    assert_select "#tax_folder_download h2", text: "Your 2026 tax folder"
    assert_select "#tax_folder_contents li", count: 3
    assert_select "#tax_folder_contents li", text: /2 rows in a spreadsheet/
    assert_select "#tax_folder_contents li", text: /1 file, named by date and place/
    assert_select "#tax_folder_contents", text: /1 receipt missing\. You can download now and again later\./
    assert_select "#tax_folder_download a[href=?][data-turbo=false]", tax_download_path(2026), text: "Download"
  end

  test "turns the download off when nothing is labelled, and says why" do
    get tax_url(2026)

    assert_select "button[disabled][aria-describedby=nothing_labelled]", text: "Get my tax folder"
    assert_select "#nothing_labelled", text: "Nothing is labelled for 2026 yet."
    assert_select "#tax_folder_download", count: 0
  end

  test "offers the download in the demo without receipts" do
    add(-100, "2026-01-01", "Red Cross").label_for_taxes(@donations)

    with_demo do
      get tax_url(2026)
    end

    assert_select "#tax_folder_contents li", count: 2
    assert_select "#tax_folder_contents", text: /receipt/i, count: 0
  end

  private
    def add(cents, date, name)
      @user.transactions.create!(amount_in_cents: cents, occurred_on: date, name:)
    end
end
