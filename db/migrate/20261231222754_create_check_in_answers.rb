class CreateCheckInAnswers < ActiveRecord::Migration[8.1]
  def change
    create_table :check_in_answers do |t|
      t.references :user, null: false, index: false, foreign_key: true
      t.date :month, null: false
      t.string :kind, null: false
      t.string :name, null: false
      t.integer :amount_in_cents, null: false
      t.boolean :to_cancel, null: false, default: false
      t.date :answered_on, null: false
      t.timestamps

      t.index %i[ user_id month kind name amount_in_cents ], unique: true, name: "index_check_in_answers_one_per_finding"
      t.check_constraint "month = date(month, 'start of month')", name: "answer_month_is_a_first_day"
      t.check_constraint "kind IN ('charged_again', 'new_monthly_charge', 'price_increase', 'large_purchase')", name: "answer_kind_is_known"
      t.check_constraint "amount_in_cents > 0", name: "answer_amount_is_positive"
      t.check_constraint "NOT (to_cancel AND kind = 'large_purchase')", name: "large_purchase_is_not_cancelled"
    end
  end
end
