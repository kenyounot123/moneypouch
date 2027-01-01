require "test_helper"

class BankAccount::ReportingTest < ActiveSupport::TestCase
  setup do
    travel_to Time.utc(2027, 1, 2, 18)
    @user = users(:one)
    @access = @user.create_simplefin_access!(status: :active)
    @december = Period.month("2026-12", today: Date.current)
  end

  test "an account that reported after the month and has been quiet all along is not behind" do
    account "Savings", reported_at: Time.utc(2027, 1, 2), balance_date: Time.utc(2027, 1, 2)
    account "No balance date", reported_at: Time.utc(2027, 1, 1), balance_date: nil

    assert_empty behind
  end

  test "an account is behind until it has reported, and its balance is dated, after the month" do
    account "Never reported", reported_at: nil, balance_date: nil
    account "Reported in the month", reported_at: Time.utc(2026, 12, 31, 23), balance_date: nil
    account "Old balance", reported_at: Time.utc(2027, 1, 2), balance_date: Time.utc(2026, 12, 31, 12)

    assert_equal [ "Never reported", "Reported in the month", "Old balance" ], behind
  end

  test "the month ends at midnight in the request's time zone" do
    account "Savings", reported_at: Time.utc(2027, 1, 1, 3), balance_date: nil

    assert_empty behind
    assert_equal [ "Savings" ], Time.use_zone("America/Los_Angeles") { behind }
  end

  test "an account with rows in both months before and none in the month is behind until a row arrives, deleted or not" do
    card = account "Card"
    add_row card, "2026-10-05"
    assert_empty behind

    add_row card, "2026-11-05"
    assert_equal [ "Card" ], behind

    add_row card, "2026-12-30"
    assert_empty behind

    @user.transactions.find_by!(occurred_on: "2026-12-30").discard
    assert_empty behind
  end

  test "leaves out accounts that are not synced, start after the month, or belong to a disconnected bank" do
    account "Skipped", status: :skipped, reported_at: nil
    account "Later", starts_on: "2027-01-01", reported_at: nil
    account "Late", starts_on: "2026-12-31", reported_at: nil

    assert_equal [ "Late" ], behind

    @access.disconnect

    assert_empty behind
  end

  private
    def account(name, status: :synced, starts_on: "2026-09-01", reported_at: Time.utc(2027, 1, 2), balance_date: Time.utc(2027, 1, 2))
      @access.bank_accounts.create!(external_id: name, name:, currency: "USD", status:, starts_on:, reported_at:, balance_date:)
    end

    def add_row(account, on)
      sync = @access.syncs.create!(finished_at: Time.current)
      transaction = @user.transactions.create!(name: "Coffee", amount_in_cents: -500, occurred_on: on)
      account.bank_transactions.create!(simplefin_sync: sync, transaction_id: transaction.id, external_id: on, amount_in_cents: -500, occurred_on: on, description: "Coffee", name_key: "coffee")
    end

    def behind
      @user.bank_accounts.behind(@december).order(:id).map(&:name)
    end
end
