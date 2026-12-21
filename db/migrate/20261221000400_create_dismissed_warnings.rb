class CreateDismissedWarnings < ActiveRecord::Migration[8.1]
  def change
    create_table :dismissed_warnings do |t|
      t.references :user, null: false, foreign_key: { on_delete: :cascade }, index: false
      t.string :key, null: false       # which warning, such as "household_size-12"
      t.string :situation, null: false # what it was about at the time. If that changes, the warning comes back.
      t.timestamps
      t.index %i[user_id key], unique: true
    end
  end
end
