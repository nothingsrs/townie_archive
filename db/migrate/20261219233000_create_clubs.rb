class CreateClubs < ActiveRecord::Migration[8.1]
  def change
    create_table :clubs do |t|
      t.references :game_save, null: false, foreign_key: true
      # Empty if the club has no leader yet, or the leader was deleted
      t.references :leader, foreign_key: { to_table: :sims, on_delete: :nullify }
      t.string :name, null: false
      t.text :description
      t.string :joining, null: false, default: "open"
      t.timestamps
    end

    create_table :club_memberships do |t|
      t.references :club, null: false, foreign_key: { on_delete: :cascade }, index: false
      t.references :sim, null: false, foreign_key: { on_delete: :cascade }
      t.timestamps
      t.index %i[club_id sim_id], unique: true
    end
  end
end
