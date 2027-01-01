# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2027_01_01_000332) do
  create_table "active_storage_attachments", force: :cascade do |t|
    t.string "name", null: false
    t.string "record_type", null: false
    t.bigint "record_id", null: false
    t.bigint "blob_id", null: false
    t.datetime "created_at", null: false
    t.index ["blob_id"], name: "index_active_storage_attachments_on_blob_id"
    t.index ["record_type", "record_id", "name", "blob_id"], name: "index_active_storage_attachments_uniqueness", unique: true
  end

  create_table "active_storage_blobs", force: :cascade do |t|
    t.string "key", null: false
    t.string "filename", null: false
    t.string "content_type"
    t.text "metadata"
    t.string "service_name", null: false
    t.bigint "byte_size", null: false
    t.string "checksum"
    t.datetime "created_at", null: false
    t.index ["key"], name: "index_active_storage_blobs_on_key", unique: true
  end

  create_table "active_storage_variant_records", force: :cascade do |t|
    t.bigint "blob_id", null: false
    t.string "variation_digest", null: false
    t.index ["blob_id", "variation_digest"], name: "index_active_storage_variant_records_uniqueness", unique: true
  end

  create_table "bank_account_former_ids", force: :cascade do |t|
    t.integer "bank_account_id", null: false
    t.integer "simplefin_access_id", null: false
    t.string "external_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["bank_account_id"], name: "index_bank_account_former_ids_on_bank_account_id"
    t.index ["simplefin_access_id", "external_id"], name: "idx_on_simplefin_access_id_external_id_bf09253704", unique: true
  end

  create_table "bank_accounts", force: :cascade do |t|
    t.integer "user_id", null: false
    t.integer "simplefin_access_id", null: false
    t.string "external_id", null: false
    t.string "name", null: false
    t.string "institution"
    t.string "currency", null: false
    t.integer "balance_in_cents"
    t.string "status", default: "pending", null: false
    t.date "starts_on"
    t.string "error_message"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "reported_at"
    t.datetime "missing_since"
    t.datetime "balance_date"
    t.index ["simplefin_access_id", "external_id"], name: "index_bank_accounts_on_simplefin_access_id_and_external_id", unique: true
    t.index ["user_id"], name: "index_bank_accounts_on_user_id"
  end

  create_table "bank_transactions", force: :cascade do |t|
    t.integer "bank_account_id", null: false
    t.integer "simplefin_sync_id", null: false
    t.integer "transaction_id", null: false
    t.string "external_id", null: false
    t.integer "amount_in_cents", null: false
    t.date "occurred_on", null: false
    t.string "description", null: false
    t.string "payee"
    t.boolean "matched", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "name_key", null: false
    t.integer "transfer_partner_id"
    t.datetime "posted_at"
    t.datetime "transacted_at"
    t.boolean "id_in_doubt", default: false, null: false
    t.index ["bank_account_id", "external_id"], name: "index_bank_transactions_on_bank_account_id_and_external_id", unique: true
    t.index ["bank_account_id", "name_key"], name: "index_bank_transactions_on_bank_account_id_and_name_key"
    t.index ["simplefin_sync_id"], name: "index_bank_transactions_on_simplefin_sync_id"
    t.index ["transaction_id"], name: "index_bank_transactions_on_transaction_id", unique: true
    t.index ["transfer_partner_id"], name: "index_bank_transactions_on_transfer_partner_id", unique: true
  end

  create_table "categories", force: :cascade do |t|
    t.integer "user_id", null: false
    t.string "name", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "import_id"
    t.boolean "income", default: false, null: false
    t.boolean "excluded", default: false, null: false
    t.index "user_id, lower(name)", name: "index_categories_on_user_id_and_lower_name", unique: true
    t.index ["import_id"], name: "index_categories_on_import_id"
  end

  create_table "check_in_answers", force: :cascade do |t|
    t.integer "user_id", null: false
    t.date "month", null: false
    t.string "kind", null: false
    t.string "name", null: false
    t.integer "amount_in_cents", null: false
    t.boolean "to_cancel", default: false, null: false
    t.date "answered_on", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id", "month", "kind", "name", "amount_in_cents"], name: "index_check_in_answers_one_per_finding", unique: true
    t.check_constraint "NOT (to_cancel AND kind = 'large_purchase')", name: "large_purchase_is_not_cancelled"
    t.check_constraint "amount_in_cents > 0", name: "answer_amount_is_positive"
    t.check_constraint "kind IN ('charged_again', 'new_monthly_charge', 'price_increase', 'large_purchase')", name: "answer_kind_is_known"
    t.check_constraint "month = date(month, 'start of month')", name: "answer_month_is_a_first_day"
  end

  create_table "check_in_completions", force: :cascade do |t|
    t.integer "user_id", null: false
    t.date "month", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id", "month"], name: "index_check_in_completions_one_per_month", unique: true
    t.check_constraint "month = date(month, 'start of month')", name: "completion_month_is_a_first_day"
  end

  create_table "duplicate_answers", force: :cascade do |t|
    t.integer "typed_transaction_id", null: false
    t.integer "bank_transaction_id", null: false
    t.boolean "same", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["bank_transaction_id"], name: "index_duplicate_answers_on_bank_transaction_id"
    t.index ["bank_transaction_id"], name: "index_duplicate_answers_one_same_per_bank_row", unique: true, where: "same"
    t.index ["typed_transaction_id", "bank_transaction_id"], name: "idx_on_typed_transaction_id_bank_transaction_id_56652cc587", unique: true
  end

  create_table "imports", force: :cascade do |t|
    t.integer "user_id", null: false
    t.string "filename", null: false
    t.text "sheet"
    t.text "columns", null: false
    t.text "category_names", default: "{}", null: false
    t.datetime "completed_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.text "money_in_names", default: "{}", null: false
    t.index ["user_id", "completed_at"], name: "index_imports_on_user_id_and_completed_at"
    t.index ["user_id"], name: "index_imports_one_draft", unique: true, where: "completed_at IS NULL"
    t.check_constraint "(completed_at IS NULL) = (sheet IS NOT NULL)", name: "draft_has_a_sheet"
  end

  create_table "rules", force: :cascade do |t|
    t.integer "user_id", null: false
    t.string "name_key", null: false
    t.string "name", null: false
    t.integer "category_id"
    t.boolean "transfer", default: false, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["category_id"], name: "index_rules_on_category_id"
    t.index ["user_id", "name_key"], name: "index_rules_on_user_id_and_name_key", unique: true
    t.check_constraint "(category_id IS NULL) = transfer", name: "rule_is_a_category_or_a_transfer"
  end

  create_table "sessions", force: :cascade do |t|
    t.integer "user_id", null: false
    t.string "ip_address"
    t.string "user_agent"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_sessions_on_user_id"
  end

  create_table "simplefin_accesses", force: :cascade do |t|
    t.integer "user_id", null: false
    t.text "access_url"
    t.string "status", default: "pending", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_simplefin_accesses_on_user_id", unique: true
  end

  create_table "simplefin_syncs", force: :cascade do |t|
    t.integer "access_id", null: false
    t.datetime "finished_at"
    t.string "failure"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "reviewed_at"
    t.integer "attempts", default: 1, null: false
    t.index ["access_id", "finished_at"], name: "index_simplefin_syncs_on_access_id_and_finished_at"
    t.index ["access_id"], name: "index_simplefin_syncs_one_running", unique: true, where: "finished_at IS NULL"
  end

  create_table "tax_labels", force: :cascade do |t|
    t.integer "user_id", null: false
    t.string "name", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index "user_id, lower(name)", name: "index_tax_labels_on_user_id_and_lower_name", unique: true
  end

  create_table "transactions", force: :cascade do |t|
    t.integer "amount_in_cents", null: false
    t.string "currency", default: "USD", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "user_id", null: false
    t.string "name", null: false
    t.date "occurred_on", null: false
    t.integer "category_id"
    t.text "shorthand"
    t.datetime "discarded_at"
    t.string "idempotency_key"
    t.boolean "transfer", default: false, null: false
    t.text "note"
    t.boolean "excluded", default: false, null: false
    t.integer "import_id"
    t.boolean "left_out_of_taxes", default: false, null: false
    t.integer "tax_label_id"
    t.index "user_id, lower(name), occurred_on", name: "index_transactions_on_user_id_and_lower_name_kept", where: "discarded_at IS NULL"
    t.index ["import_id"], name: "index_transactions_on_import_id"
    t.index ["user_id", "idempotency_key"], name: "index_transactions_on_user_id_and_idempotency_key", unique: true, where: "idempotency_key IS NOT NULL"
    t.index ["user_id", "occurred_on", "category_id", "amount_in_cents"], name: "index_transactions_on_user_id_and_occurred_on_kept", where: "discarded_at IS NULL"
    t.index ["user_id", "occurred_on"], name: "index_transactions_on_user_id_and_occurred_on"
    t.index ["user_id", "tax_label_id", "occurred_on"], name: "index_transactions_on_user_id_and_tax_label_id_kept", where: "tax_label_id IS NOT NULL AND discarded_at IS NULL"
    t.check_constraint "NOT (left_out_of_taxes AND tax_label_id IS NOT NULL)", name: "left_out_of_taxes_has_no_label"
    t.check_constraint "NOT (transfer AND category_id IS NOT NULL)", name: "transfer_has_no_category"
  end

  create_table "users", force: :cascade do |t|
    t.string "username", null: false
    t.string "password_digest", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "mode", default: "light", null: false
    t.string "time_zone", default: "UTC", null: false
    t.string "seen_version", null: false
    t.string "theme", default: "pouch", null: false
    t.boolean "registration_open", default: false, null: false
    t.string "origin"
    t.boolean "single_key_shortcuts", default: true, null: false
    t.datetime "expires_at"
    t.boolean "get_started_hidden", default: false, null: false
    t.index ["expires_at"], name: "index_users_on_expires_at", where: "expires_at IS NOT NULL"
    t.index ["username"], name: "index_users_on_username", unique: true
    t.check_constraint "mode IN ('light', 'dark')", name: "mode_is_light_or_dark"
    t.check_constraint "theme IN ('pouch', 'graphite', 'moss', 'tide', 'ember', 'rose', 'plum')", name: "theme_is_known"
  end

  add_foreign_key "active_storage_attachments", "active_storage_blobs", column: "blob_id"
  add_foreign_key "active_storage_variant_records", "active_storage_blobs", column: "blob_id"
  add_foreign_key "bank_account_former_ids", "bank_accounts"
  add_foreign_key "bank_account_former_ids", "simplefin_accesses"
  add_foreign_key "bank_accounts", "simplefin_accesses"
  add_foreign_key "bank_accounts", "users"
  add_foreign_key "bank_transactions", "bank_accounts"
  add_foreign_key "bank_transactions", "bank_transactions", column: "transfer_partner_id", on_delete: :nullify
  add_foreign_key "bank_transactions", "simplefin_syncs"
  add_foreign_key "bank_transactions", "transactions"
  add_foreign_key "categories", "imports", on_delete: :nullify
  add_foreign_key "categories", "users"
  add_foreign_key "check_in_answers", "users"
  add_foreign_key "check_in_completions", "users"
  add_foreign_key "duplicate_answers", "bank_transactions", on_delete: :cascade
  add_foreign_key "duplicate_answers", "transactions", column: "typed_transaction_id", on_delete: :cascade
  add_foreign_key "imports", "users"
  add_foreign_key "rules", "categories", on_delete: :cascade
  add_foreign_key "rules", "users", on_delete: :cascade
  add_foreign_key "sessions", "users"
  add_foreign_key "simplefin_accesses", "users"
  add_foreign_key "simplefin_syncs", "simplefin_accesses", column: "access_id"
  add_foreign_key "tax_labels", "users"
  add_foreign_key "transactions", "categories"
  add_foreign_key "transactions", "imports", on_delete: :nullify
  add_foreign_key "transactions", "tax_labels"
  add_foreign_key "transactions", "users"
end
