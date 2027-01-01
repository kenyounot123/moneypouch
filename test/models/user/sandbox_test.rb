require "test_helper"

class User::SandboxTest < ActiveSupport::TestCase
  include SimplefinTestHelper

  test "a sandbox is a fresh account full of sample transactions that expires in a day" do
    freeze_time

    sandbox = User.create_sandbox

    assert sandbox.sandbox?
    assert_equal 24.hours.from_now, sandbox.expires_at
    assert_match(/\Avisitor-/, sandbox.username)
    assert_operator sandbox.transactions.count, :>, User::Sandbox::SAMPLE_PURCHASES
    assert_not users(:one).sandbox?
  end

  test "a new sandbox has the three tax labels" do
    sandbox = User.create_sandbox

    assert_equal [ "Donations", "Medical", "Side work" ], sandbox.tax_labels.alphabetically.pluck(:name)
  end

  test "a sandbox's sample history is enough to bring up last month" do
    sandbox = User.create_sandbox

    assert CheckIn.ready_for(sandbox, today: Date.current)
  end

  test "deleting expired sandboxes leaves no row behind and keeps everyone else" do
    travel_to Time.utc(2026, 10, 6, 18)
    before = row_counts
    sandbox = User.create_sandbox
    fill_every_table_for(sandbox)
    unexpired = User.create_sandbox

    travel 25.hours
    unexpired.update!(expires_at: 1.hour.from_now)
    perform_enqueued_jobs { User.delete_expired_sandboxes }

    assert_empty stored_keys
    assert_not User.exists?(sandbox.id)
    assert User.exists?(unexpired.id)
    unexpired.destroy!
    assert_equal before, row_counts
  end

  test "deleting expired sandboxes does nothing when there are none" do
    before = row_counts

    User.delete_expired_sandboxes

    assert_equal before, row_counts
  end

  test "a sandbox never owns the server, even when it is the oldest account" do
    sandbox = User.create_sandbox
    sandbox.update!(created_at: 1.year.ago)

    assert_equal users(:one), User.owner
    assert_not sandbox.owner?
  end

  test "registration is closed in the demo, even before anyone has an account" do
    Transaction.delete_all
    User.destroy_all

    with_demo do
      assert_not User.registration_open?
    end
    assert User.registration_open?
  end

  private
    def fill_every_table_for(user)
      labelled = user.transactions.first
      labelled.label_for_taxes(user.tax_labels.first)
      give_receipt(labelled)
      labelled.discard
      give_receipt(user.transactions.first, JPEG)
      user.sessions.create!
      user.remember(BankTransaction::Name.new(payee: "Blue Bottle", description: ""), Transaction::Categorization.new(category: user.categories.first))
      user.start_import(import_file("personal.csv"))
      user.check_in_answers.create!(month: "2026-12-01", kind: "large_purchase", name: "ikea", amount_in_cents: 24_000, answered_on: "2027-01-02")
      user.check_in_completions.create!(month: "2026-12-01")

      access = connect_simplefin(user)
      activate(access)

      assert user.bank_transactions.any?, "the sandbox has bank rows to delete"
      assert user.rules.any?, "the sandbox has a rule to delete"
      assert user.imports.any?, "the sandbox has an import to delete"
      assert user.check_in_answers.any?, "the sandbox has a check-in answer to delete"
      assert user.check_in_completions.any?, "the sandbox has a finished check-in to delete"
    end

    def row_counts
      tables = ActiveRecord::Base.connection.tables - %w[ schema_migrations ar_internal_metadata ]
      tables.index_with { |table| ActiveRecord::Base.connection.select_value("SELECT COUNT(*) FROM #{table}") }
    end
end
