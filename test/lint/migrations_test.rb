require "test_helper"

class MigrationsTest < ActiveSupport::TestCase
  DUPLICATE_ANSWERS_ADDED = 20261124180000
  SCHEMA_CHANGES = %w[
    add_column add_reference add_belongs_to add_foreign_key add_check_constraint add_timestamps
    remove_column remove_columns remove_reference remove_belongs_to remove_foreign_key remove_check_constraint remove_timestamps
    change_column change_column_null change_column_default change_table
  ]
  CHANGES_TRANSACTIONS = /\b(?:#{SCHEMA_CHANGES.join("|")})[\s(]+[:"']transactions\b/
  OUTSIDE_A_TRANSACTION = /^\s*disable_ddl_transaction!/

  test "a migration that can rebuild transactions runs outside the DDL transaction" do
    unsafe = later_migrations.select do |path|
      source = path.read
      source.match?(CHANGES_TRANSACTIONS) && !source.match?(OUTSIDE_A_TRANSACTION)
    end

    assert unsafe.empty?, <<~MESSAGE
      SQLite can rebuild transactions for these, on the way up or back. Inside a migration's
      transaction, dropping the old table deletes every row of duplicate_answers. Call
      disable_ddl_transaction! and wrap what must be atomic yourself.

      #{unsafe.map { |path| path.relative_path_from(Rails.root) }.join("\n")}
    MESSAGE
  end

  private
    def later_migrations
      Rails.root.glob("db/migrate/*.rb").select { |path| path.basename.to_s.to_i > DUPLICATE_ANSWERS_ADDED }
    end
end
