class CreateCheckInCompletions < ActiveRecord::Migration[8.1]
  def change
    create_table :check_in_completions do |t|
      t.references :user, null: false, index: false, foreign_key: true
      t.date :month, null: false
      t.timestamps

      t.index %i[ user_id month ], unique: true, name: "index_check_in_completions_one_per_month"
      t.check_constraint "month = date(month, 'start of month')", name: "completion_month_is_a_first_day"
    end
  end
end
