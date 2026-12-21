class CreateClubDetails < ActiveRecord::Migration[8.1]
  def change
    # Shared game data: the same for every player
    create_table :activities do |t|
      t.string :name, null: false, index: { unique: true }
      t.string :category, null: false
      t.string :pack, null: false
      t.timestamps
    end

    create_table :skills do |t|
      t.string :name, null: false, index: { unique: true }
      t.string :pack, null: false
      t.boolean :club_requirement, null: false, default: false
      t.timestamps
    end

    create_table :traits do |t|
      t.string :name, null: false, index: { unique: true }
      t.string :category, null: false
      t.string :pack, null: false
      t.timestamps
    end

    create_table :club_activities do |t|
      t.references :club, null: false, foreign_key: { on_delete: :cascade }, index: false
      t.references :activity, null: false, foreign_key: true
      t.timestamps
      t.index %i[club_id activity_id], unique: true
    end

    create_table :club_requirements do |t|
      t.references :club, null: false, foreign_key: { on_delete: :cascade }
      t.string :kind, null: false
      t.string :value, null: false
      t.integer :level # only for skills
      t.timestamps
    end

    # A club meets at one lot, at any lot of a type, or nowhere in particular
    add_reference :clubs, :hangout_lot, foreign_key: { to_table: :save_lots, on_delete: :nullify }
    add_reference :clubs, :hangout_lot_type, foreign_key: { to_table: :lot_types }
  end
end
