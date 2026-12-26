class CreateGuestbookNotes < ActiveRecord::Migration[8.1]
  def change
    create_table :guestbook_notes do |t|
      t.references :user, null: false, foreign_key: { on_delete: :cascade }
      t.string :name, null: false # the name they chose to show
      t.text :message, null: false
      t.string :color, default: "yellow", null: false
      t.string :status, default: "waiting", null: false
      t.timestamps
    end
    add_index :guestbook_notes, %i[status created_at]
  end
end
