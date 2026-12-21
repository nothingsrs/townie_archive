class CreateModAttachments < ActiveRecord::Migration[8.1]
  def change
    # Links a library entry to one Sim, household or lot
    create_table :mod_attachments do |t|
      t.references :mod, null: false, foreign_key: { on_delete: :cascade }
      t.references :sim, foreign_key: { on_delete: :cascade }, index: false
      t.references :household, foreign_key: { on_delete: :cascade }, index: false
      t.references :save_lot, foreign_key: { on_delete: :cascade }, index: false
      t.timestamps

      t.index %i[sim_id mod_id], unique: true
      t.index %i[household_id mod_id], unique: true
      t.index %i[save_lot_id mod_id], unique: true
      t.check_constraint "num_nonnulls(sim_id, household_id, save_lot_id) = 1", name: "mod_attachments_have_one_record"
    end
  end
end
