# Traits get a kind and the ages that can have them, and Sims get their traits.
# A trait's name can repeat across kinds (Clingy is a toddler trait and a childhood phase), so names are unique per kind.
class AddTraitsToSims < ActiveRecord::Migration[8.1]
  def change
    change_table :traits, bulk: true do |t|
      t.string :kind, null: false, default: "personality"
      t.string :ages, array: true, null: false, default: []
      t.boolean :club_requirement, null: false, default: false
    end
    change_column_null :traits, :category, true
    remove_index :traits, :name, unique: true
    add_index :traits, %i[name kind], unique: true

    create_table :sim_traits do |t|
      t.references :sim, null: false, foreign_key: { on_delete: :cascade }, index: false
      t.references :trait, null: false, foreign_key: true
      t.timestamps
    end
    add_index :sim_traits, %i[sim_id trait_id], unique: true
  end
end
