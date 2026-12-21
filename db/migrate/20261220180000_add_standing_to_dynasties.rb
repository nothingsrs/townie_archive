class AddStandingToDynasties < ActiveRecord::Migration[8.1]
  def change
    change_table :dynasties do |t|
      t.integer :prestige, null: false, default: 1
      t.integer :unity, null: false, default: 1
      # Short lists of names, such as [ "Bold", "Caring" ]
      t.string :ideals, array: true, null: false, default: []
      t.string :skills, array: true, null: false, default: []
    end

    # An alliance or a rivalry. Each pair of dynasties has one row, so it can't be both.
    create_table :dynasty_relationships do |t|
      t.references :dynasty, null: false, foreign_key: { on_delete: :cascade }, index: false
      t.references :other, null: false, foreign_key: { to_table: :dynasties, on_delete: :cascade }
      t.string :kind, null: false
      t.timestamps
      t.index %i[dynasty_id other_id], unique: true
      t.check_constraint "dynasty_id < other_id", name: "dynasty_relationships_in_order"
    end
  end
end
