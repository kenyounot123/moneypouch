require "test_helper"

class Transaction::DownloadTest < ActiveSupport::TestCase
  test "a download imported into another account brings back every row" do
    one = users(:one)
    one.transactions.create!(name: "Rent", amount_in_cents: -210_000, occurred_on: "2026-10-02", excluded: true)
    one.transactions.create!(name: "Ramen, \"spicy\"", amount_in_cents: -1_825, occurred_on: "2026-10-03", note: "With Jo and Sam\n\n  Split it three ways", category: categories(:food))
    one.transactions.create!(name: "Blue Bottle", amount_in_cents: -550, occurred_on: "2026-10-01", category: categories(:food))
    one.transactions.create!(name: "To savings", amount_in_cents: -50_000, occurred_on: "2026-10-04", transfer: true)
    one.transactions.create!(name: "Pharmacy", amount_in_cents: -3_460, occurred_on: "2026-10-05").label_for_taxes(tax_labels(:medical))

    import = users(:two).imports.create!(file: upload("download.csv", one.transactions.to_csv))
    import.complete

    assert_predicate import.reload, :completed?
    assert_equal facts(one), facts(users(:two))
  end

  test "a download imported into the account it came from adds nothing, typed-in and bank rows alike" do
    travel_to Time.utc(2026, 10, 6, 18)
    one = users(:one)
    activate(connect_simplefin(one))
    one.transactions.create!(name: "Blue Bottle", amount_in_cents: -550, occurred_on: "2026-10-01", category: categories(:food))
    assert one.transactions.typed_in.exists? && one.transactions.joins(:bank_transaction).exists?

    import = one.imports.create!(file: upload("download.csv", one.transactions.to_csv))

    assert_equal [ 0, one.transactions.count ], [ import.tally.adding, import.tally.already_here.size ]
    assert_no_difference -> { Transaction.count } do
      import.complete
    end
  end

  test "a download ends with the tax label, blank for a row without one" do
    one = users(:one)
    transactions(:coffee).label_for_taxes(tax_labels(:medical))
    transactions(:paycheck).leave_out_of_taxes

    rows = CSV.parse(one.transactions.to_csv, headers: true)

    assert_equal "Tax label", rows.headers.last
    assert_equal({ "Blue Bottle" => "Medical", "Paycheck" => nil }, rows.to_h { |row| [ row["Name"], row["Tax label"] ] })
  end

  private
    def facts(user)
      user.transactions.includes(:category).order(:occurred_on, :name, :amount_in_cents).map do |transaction|
        [ transaction.occurred_on, transaction.name, transaction.amount_in_cents, transaction.category&.name, transaction.transfer?, transaction.excluded?, transaction.note ]
      end
    end
end
