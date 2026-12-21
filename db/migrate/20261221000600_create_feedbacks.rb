class CreateFeedbacks < ActiveRecord::Migration[8.1]
  def change
    create_table :feedbacks do |t|
      t.references :user, null: false, foreign_key: { on_delete: :cascade }
      t.string :kind, null: false
      t.text :message, null: false
      t.string :page # where they were, such as "/sims/12"
      t.timestamps
    end
  end
end
