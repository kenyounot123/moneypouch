require "test_helper"

class Transactions::TaxAnswersControllerTest < ActionDispatch::IntegrationTest
  setup do
    sign_in_as(users(:one))
    @coffee = transactions(:coffee)
  end

  test "an id labels the row and redirects back" do
    patch transaction_tax_answer_url(@coffee), params: { tax_answer: { tax_label_id: tax_labels(:medical).id } }, headers: { "HTTP_REFERER" => root_url }

    assert_redirected_to root_url
    assert_equal 303, response.status
    assert_equal tax_labels(:medical), @coffee.reload.tax_label
  end

  test "a blank id means Not for taxes" do
    @coffee.label_for_taxes(tax_labels(:medical))

    patch transaction_tax_answer_url(@coffee), params: { tax_answer: { tax_label_id: "" } }

    assert_equal [ nil, true ], [ @coffee.reload.tax_label, @coffee.left_out_of_taxes? ]
  end

  test "destroy clears the answer" do
    @coffee.leave_out_of_taxes

    delete transaction_tax_answer_url(@coffee)

    assert_equal [ nil, false ], [ @coffee.reload.tax_label, @coffee.left_out_of_taxes? ]
  end

  test "another user's label is not found" do
    patch transaction_tax_answer_url(@coffee), params: { tax_answer: { tax_label_id: tax_labels(:medical_two).id } }

    assert_response :not_found
    assert_nil @coffee.reload.tax_label
  end

  test "another user's transaction is not found" do
    sign_in_as(users(:two))

    patch transaction_tax_answer_url(@coffee), params: { tax_answer: { tax_label_id: tax_labels(:medical_two).id } }
    assert_response :not_found

    delete transaction_tax_answer_url(@coffee)
    assert_response :not_found
    assert_nil @coffee.reload.tax_label
  end

  test "a labelled row is tagged and its folder button carries the choice" do
    @coffee.label_for_taxes(tax_labels(:medical))

    get transactions_url(month: "2026-10")

    assert_select "li#transaction_#{@coffee.id} span", text: "Taxes: Medical"
    assert_select "li#transaction_#{@coffee.id} button[aria-label=Taxes][data-tax-answer-choice-param=?]", tax_labels(:medical).id.to_s
    assert_select "li#transaction_#{transactions(:paycheck).id} button[aria-label=Taxes]:not([data-tax-answer-choice-param])"
  end

  test "one menu per page offers the labels, Not for taxes and Edit labels" do
    get transactions_url(month: "2026-10")

    assert_select "#tax_menu", 1
    assert_select "#tax_menu button[type=submit]", 4 do |buttons|
      assert_equal [ "Donations", "Medical", "Side work", "Not for taxes" ], buttons.map { |button| button.text.squish }
    end
    assert_select "#tax_menu a[href=?]", settings_path(anchor: "tax_labels"), text: "Edit labels"
  end

  test "a category page has the menu too" do
    get category_url(categories(:food), span: "12m")

    assert_select "#tax_menu", 1
  end

  test "the sheet's Taxes field shows the row's answer" do
    get edit_transaction_url(@coffee)
    assert_select "select#sheet_taxes option[selected]", text: "Not answered"

    @coffee.label_for_taxes(tax_labels(:medical))
    get edit_transaction_url(@coffee)
    assert_select "select#sheet_taxes option[selected]", text: "Medical"

    @coffee.leave_out_of_taxes
    get edit_transaction_url(@coffee)
    assert_select "select#sheet_taxes option[selected]", text: "Not for taxes"
  end

  test "searching by label lists those rows, and the popup gets every label" do
    @coffee.label_for_taxes(tax_labels(:side_work))

    get transactions_url(q: "!side")

    assert_select "[data-field=token][data-kind=tax_label]", text: /Taxes: Side work/
    assert_select "main li[id^=transaction_]", 1
    assert_select "li#transaction_#{@coffee.id}"
    assert_select "main[data-search-tax-labels-value*=?]", { name: "Side work", token: "!sidework" }.to_json
  end

  test "an unknown label says so" do
    get transactions_url(q: "!foo")

    assert_select "[data-field=token][title=?]", "No tax label matches “foo”."
  end

  test "the list reads the database the same number of times however many rows are labelled" do
    @coffee.label_for_taxes(tax_labels(:medical))
    get transactions_url(month: "2026-10")
    one = count_queries { get transactions_url(month: "2026-10") }

    transactions(:paycheck).label_for_taxes(tax_labels(:donations))
    5.times { |index| users(:one).transactions.create!(name: "Shop #{index}", amount_in_cents: -100, occurred_on: "2026-10-02").label_for_taxes(tax_labels(:side_work)) }

    assert_equal one, count_queries { get transactions_url(month: "2026-10") }
    assert_select "main li[id^=transaction_] span", text: "Taxes: Side work", count: 5
  end
end
