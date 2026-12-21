class CreateSmallBusinesses < ActiveRecord::Migration[8.1]
  def up
    create_table :small_businesses do |t|
      t.references :game_save, null: false, foreign_key: true
      # A business belongs to its Sim, so it goes when they do
      t.references :owner, null: false, foreign_key: { to_table: :sims, on_delete: :cascade }
      t.string :name, null: false
      t.string :kind
      t.string :location, null: false, default: "home"
      # Only for a separate lot. Each lot holds one business.
      t.references :save_lot, foreign_key: { on_delete: :nullify }, index: { unique: true }
      t.timestamps
    end

    # Small business venues belong to a Sim now, so households no longer own them
    execute <<~SQL
      UPDATE save_lots SET owner_id = NULL
      FROM lot_types WHERE lot_types.id = save_lots.lot_type_id AND lot_types.name = 'Small Business Venue'
    SQL
  end

  def down
    drop_table :small_businesses
  end
end
