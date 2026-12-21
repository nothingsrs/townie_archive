class CreateUnitsAndRentalOwners < ActiveRecord::Migration[8.1]
  def change
    create_table :units do |t|
      t.references :save_lot, null: false, foreign_key: { on_delete: :cascade }
      t.string :name, null: false
      t.timestamps
    end

    # A household in a unit also keeps the rental's save_lot_id, so "where do they live?"
    # works the same for everyone. Outside units, a lot still holds one household.
    add_reference :households, :unit, foreign_key: { on_delete: :nullify }, index: { unique: true }
    remove_index :households, :save_lot_id, unique: true
    add_index :households, :save_lot_id, unique: true, where: "unit_id IS NULL"

    add_reference :save_lots, :owner, foreign_key: { to_table: :households, on_delete: :nullify }
    add_reference :game_saves, :default_rental_owner, foreign_key: { to_table: :households, on_delete: :nullify }
  end
end
