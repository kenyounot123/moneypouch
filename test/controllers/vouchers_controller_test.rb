require "test_helper"

class VouchersControllerTest < ActionDispatch::IntegrationTest
  setup do
    sign_in_as(users(:one))
  end

  test "holds back ok and the missing amount while the shorthand has none" do
    get voucher_url(shorthand: "coffee")

    assert_response :success
    assert_select "turbo-frame#voucher", text: /\A\s*Uncategorized · Today\s+format:/
  end

  test "sums up what the shorthand would save without repeating the name" do
    get voucher_url(shorthand: "Blue Bottle +2400 yesterday")

    assert_select "turbo-frame#voucher [data-inferred-category=Food]", text: /\A\s*ok · \+\$2,400.00 · Food · Yesterday\s+format:/
  end

  test "reads the line part by part, checking the name and the amount once each is read" do
    get voucher_url(shorthand: "Chipotle")

    assert_select "[data-reading=name] .icon--check"
    assert_select "[data-reading=name] span.font-medium", text: "Chipotle"
    assert_select "[data-reading=amount] .icon--check", count: 0
    assert_select "[data-reading=amount] p", text: "Required"

    get voucher_url(shorthand: "Chipotle 11.25")

    assert_select "[data-reading=amount] .icon--check"
    assert_select "[data-reading=amount] .text-amount", text: "$11.25"
    assert_select "[data-reading=date] span.truncate.text-date", count: 0
    assert_select "[data-reading=date] p", text: /Today/
    assert_select "[data-reading=category] p", text: /None yet/
  end

  test "reads money in in the success color, a typed day in the date color, and a category in the category color" do
    get voucher_url(shorthand: "paycheck +2400 yesterday #salary")

    assert_select "[data-reading=amount] .text-success", text: "+$2,400.00"
    assert_select "[data-reading=date] span.truncate.text-date", text: "Yesterday"
    assert_select "[data-reading=category] span.truncate.text-category", text: "salary"
  end

  test "marks where the amount, date, and category sit, counting as the field does" do
    get voucher_url(shorthand: "🍩 Blue Bottle 5.50 @yesterday #food")
    assert_select "[data-marks=?]", [ [ "amount", 15, 19 ], [ "date", 20, 30 ], [ "category", 31, 36 ] ].to_json

    get voucher_url(shorthand: "paycheck +2400 @")
    assert_select "[data-marks=?]", [ [ "money_in", 9, 14 ], [ "date", 15, 16 ] ].to_json
  end

  test "names the tax label the line would save and marks it" do
    get voucher_url(shorthand: "CVS 24.10 !med")

    assert_select "turbo-frame#voucher", text: /ok · \$24.10 · Uncategorized · Taxes: Medical · Today/
    assert_select "[data-reading=taxes] .text-tax", text: "Medical"
    assert_select "[data-marks=?]", [ [ "amount", 4, 9 ], [ "tax_label", 10, 14 ] ].to_json
  end

  test "holds back ok and the tax label for a word that matches none" do
    get voucher_url(shorthand: "coffee 5 !nope")

    assert_select "turbo-frame#voucher", text: /\A\s*\$5.00 · Uncategorized · Today\s+format:/
    assert_select "[data-reading=taxes]", count: 0
  end

  test "puts money in with no category in Income, and leaves money out Uncategorized" do
    get voucher_url(shorthand: "Bonus +2000")
    assert_select "turbo-frame#voucher", text: /ok · \+\$2,000.00 · Income · Today/

    get voucher_url(shorthand: "Parking 8")
    assert_select "turbo-frame#voucher", text: /ok · \$8.00 · Uncategorized · Today/
  end

  test "marks a category the user has not saved" do
    get voucher_url(shorthand: "lunch 12 #brandnew")

    assert_select "turbo-frame#voucher", text: /New category\s+brandnew/
    assert_select "[data-inferred-category]", count: 0
  end

  test "never shows another user's categories" do
    sign_in_as(users(:two))
    get voucher_url(shorthand: "Blue Bottle 6")

    assert_select "turbo-frame#voucher", text: /Uncategorized/
    assert_select "turbo-frame#voucher", text: /Food/, count: 0
  end

  test "reads today in the browser's time zone" do
    travel_to Time.utc(2026, 10, 4, 12) do
      cookies[:time_zone] = "Pacific/Kiritimati"
      get voucher_url(shorthand: "tea 3 oct 4")
      assert_select "turbo-frame#voucher", text: /Yesterday/

      cookies[:time_zone] = "Not/AZone"
      get voucher_url(shorthand: "tea 3 oct 4")
      assert_select "turbo-frame#voucher", text: /Today/
    end
  end

  test "shows the format and the parts still to type for empty shorthand" do
    get voucher_url(shorthand: "")

    assert_select "turbo-frame#voucher", text: /\A\s*format: coffee 5.50 @yesterday #food !medical\s+money in: paycheck \+2400\s+Name\s+Required/
  end

  test "offers a used name only when asked" do
    get voucher_url(shorthand: "blu", complete: "1")
    assert_select "[data-shorthand='blu'][data-completion='Blue Bottle'][data-inferred-category=Food]", text: /Food · Today/

    get voucher_url(shorthand: "Blu")
    assert_select "[data-completion]", count: 0
  end

  test "infers the category for shorthand ending in a bare hash" do
    get voucher_url(shorthand: "Blue Bottle 6.40 #")

    assert_select "[data-inferred-category=Food]", text: /ok · \$6.40 · Food/
  end

  test "answers what a typed date fragment aims at" do
    travel_to Time.utc(2026, 9, 27, 12) do
      get voucher_url(shorthand: "coffee 5 @sep", calendar: "sep")
      assert_select "[data-calendar=?]", { fragment: "sep", aim: { on: "2026-09-27", exact: false } }.to_json

      get voucher_url(shorthand: "coffee 5 @sep 26 2025", calendar: "sep 26 2025")
      assert_select "[data-calendar=?]", { fragment: "sep 26 2025", aim: { on: "2025-09-26", exact: true } }.to_json

      get voucher_url(shorthand: "coffee 5 @202", calendar: "202")
      assert_select "[data-calendar=?]", { fragment: "202", aim: { on: nil, exact: false } }.to_json

      get voucher_url(shorthand: "coffee 5 @13/40", calendar: "13/40")
      assert_select "[data-calendar=?]", { fragment: "13/40", aim: nil }.to_json
    end
  end

  test "answers no date fragment unless asked" do
    get voucher_url(shorthand: "coffee 5 @sep")
    assert_select "[data-calendar]", count: 0

    get voucher_url(shorthand: "coffee 5 @", calendar: "")
    assert_select "[data-calendar]", count: 0
  end
end
