class AddTaxLabels < ActiveRecord::Migration[8.1]
  disable_ddl_transaction!

  def up
    transaction do
      create_table :tax_labels do |t|
        t.references :user, null: false, index: false, foreign_key: true
        t.string :name, null: false
        t.timestamps

        t.index "user_id, lower(name)", unique: true, name: "index_tax_labels_on_user_id_and_lower_name"
      end

      add_column :transactions, :left_out_of_taxes, :boolean, default: false, null: false

      execute <<~SQL
        ALTER TABLE transactions ADD COLUMN tax_label_id integer REFERENCES tax_labels (id)
        CONSTRAINT left_out_of_taxes_has_no_label CHECK (NOT (left_out_of_taxes AND tax_label_id IS NOT NULL))
      SQL

      add_index :transactions, %i[ user_id tax_label_id occurred_on ], where: "tax_label_id IS NOT NULL AND discarded_at IS NULL",
        name: "index_transactions_on_user_id_and_tax_label_id_kept"

      execute <<~SQL
        INSERT INTO tax_labels (user_id, name, created_at, updated_at)
        WITH starters (name) AS (VALUES ('Donations'), ('Medical'), ('Side work'))
        SELECT users.id, starters.name, CURRENT_TIMESTAMP, CURRENT_TIMESTAMP FROM users, starters
      SQL
    end
  end

  def down
    disable_referential_integrity do
      transaction do
        remove_index :transactions, name: "index_transactions_on_user_id_and_tax_label_id_kept"
        remove_check_constraint :transactions, name: "left_out_of_taxes_has_no_label"
        remove_column :transactions, :tax_label_id
        remove_column :transactions, :left_out_of_taxes
        drop_table :tax_labels
      end
    end
  end
end
