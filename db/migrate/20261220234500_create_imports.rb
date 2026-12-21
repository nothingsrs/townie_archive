class CreateImports < ActiveRecord::Migration[8.1]
  def change
    # An import that isn't finished yet. Each player has one at most, and it's deleted once it's done.
    create_table :imports do |t|
      t.references :user, null: false, foreign_key: { on_delete: :cascade }, index: { unique: true }
      t.references :game_save, null: false, foreign_key: { on_delete: :cascade }
      t.string :source, null: false
      t.jsonb :tabs, null: false, default: []
      t.jsonb :fixes, null: false, default: {}
      t.string :left_out, array: true, null: false, default: []
      t.timestamps
    end
  end
end
