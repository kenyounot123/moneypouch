class AddAttemptsToSimplefinSyncs < ActiveRecord::Migration[8.1]
  def change
    add_column :simplefin_syncs, :attempts, :integer, null: false, default: 1
  end
end
