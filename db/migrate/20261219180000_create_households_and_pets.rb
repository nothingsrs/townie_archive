class CreateHouseholdsAndPets < ActiveRecord::Migration[8.1]
  def change
    create_table :households do |t|
      t.references :game_save, null: false, foreign_key: true
      # Empty means no home. The unique index allows one household per lot.
      t.references :save_lot, foreign_key: { on_delete: :nullify }, index: { unique: true }
      t.string :name, null: false
      t.integer :funds
      t.integer :generation, null: false, default: 1
      t.boolean :ea_family, null: false, default: false
      t.boolean :roommates, null: false, default: false
      t.string :gallery_url
      t.text :notes
      t.timestamps
    end

    create_table :pets do |t|
      t.references :household, null: false, foreign_key: true
      t.string :name, null: false
      t.string :species, null: false
      t.string :breed
      t.timestamps
    end
  end
end
