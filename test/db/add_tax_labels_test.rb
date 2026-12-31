require "test_helper"

class AddTaxLabelsTest < ActiveSupport::TestCase
  self.use_transactional_tests = false

  VERSION = 20261231224728

  setup do
    access = connect_simplefin
    checking = access.bank_accounts.find_by!(external_id: "Demo Checking")
    typed, from_bank = 2.times.map { users(:one).transactions.create!(name: "Pharmacy", amount_in_cents: -2_000, occurred_on: Date.new(2026, 10, 2)) }
    bank_transaction = checking.bank_transactions.create!(simplefin_sync: access.syncs.create!, transaction_id: from_bank.id, external_id: "pharmacy",
      amount_in_cents: from_bank.amount_in_cents, occurred_on: from_bank.occurred_on, description: "PHARMACY", name_key: "pharmacy")
    Transaction::DuplicateAnswer.create!(typed_transaction: typed, bank_transaction:, same: true)
  end

  teardown do
    unless connection.table_exists?(:tax_labels)
      migrate(:up)
    end
    connection.truncate_tables(*connection.tables - %w[ schema_migrations ar_internal_metadata ])
  end

  test "keeps the saved duplicate answers going back, upgrading and going back again" do
    migrate(:down)

    assert_not connection.column_exists?(:transactions, :tax_label_id)
    assert_equal 1, Transaction::DuplicateAnswer.count

    migrate(:up)

    assert_equal 1, Transaction::DuplicateAnswer.count
    assert_equal [ "Donations", "Medical", "Side work" ], label_names_of(users(:one))
    assert_equal [ "Donations", "Medical", "Side work" ], label_names_of(users(:two))

    migrate(:down)

    assert_equal 1, Transaction::DuplicateAnswer.count
  end

  private
    def migrate(direction)
      verbose, ActiveRecord::Migration.verbose = ActiveRecord::Migration.verbose, false
      ActiveRecord::Base.connection_pool.migration_context.run(direction, VERSION)
    ensure
      ActiveRecord::Migration.verbose = verbose
    end

    def label_names_of(user)
      connection.select_values("SELECT name FROM tax_labels WHERE user_id = #{user.id.to_i} ORDER BY name")
    end

    def connection
      ActiveRecord::Base.lease_connection
    end
end
