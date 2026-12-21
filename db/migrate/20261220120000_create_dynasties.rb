class CreateDynasties < ActiveRecord::Migration[8.1]
  def change
    create_table :dynasties do |t|
      t.references :game_save, null: false, foreign_key: true
      t.string :name, null: false
      t.timestamps
    end

    create_table :dynasty_memberships do |t|
      t.references :dynasty, null: false, foreign_key: { on_delete: :cascade }
      # A Sim can only be in one dynasty at a time
      t.references :sim, null: false, foreign_key: { on_delete: :cascade }, index: { unique: true }
      t.string :role, null: false, default: "member"
      t.timestamps
      # One head and one heir for each dynasty
      t.index %i[dynasty_id role], unique: true, where: "role IN ('head', 'heir')"
    end
  end
end
