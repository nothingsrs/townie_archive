# The game's relationship labels, and the relationships between Sims in a save. Each pair is saved once.
class CreateRelationships < ActiveRecord::Migration[8.1]
  def change
    create_table :relationship_types do |t|
      t.string :name, null: false
      t.string :kind, null: false
      t.string :feminine, null: false
      t.string :masculine, null: false
      t.string :reverse_name, null: false
      t.string :ages, array: true, null: false, default: []
      t.string :pack, null: false
      t.integer :position, null: false, default: 0
      t.timestamps
    end
    add_index :relationship_types, :name, unique: true

    create_table :relationships do |t|
      t.references :sim, null: false, foreign_key: { on_delete: :cascade }, index: false
      t.references :other_sim, null: false, foreign_key: { to_table: :sims, on_delete: :cascade }
      t.references :relationship_type, null: false, foreign_key: true
      t.timestamps
    end
    add_index :relationships, %i[sim_id other_sim_id]
  end
end
