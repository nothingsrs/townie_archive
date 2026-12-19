class CreateWorldsAndLots < ActiveRecord::Migration[8.1]
  def change
    # Shared game data: the same for every player
    create_table :worlds do |t|
      t.string :name, null: false, index: { unique: true }
      t.string :pack, null: false
      t.boolean :destination, null: false, default: false
      t.text :description
      t.integer :position, null: false, default: 0
      t.timestamps
    end

    create_table :neighbourhoods do |t|
      t.references :world, null: false, foreign_key: true, index: false
      t.string :name, null: false
      t.integer :position, null: false, default: 0
      t.timestamps
      t.index %i[world_id name], unique: true
    end

    create_table :lot_types do |t|
      t.string :name, null: false, index: { unique: true }
      t.string :category, null: false
      t.boolean :residential, null: false, default: false
      t.string :pack
      t.timestamps
    end

    create_table :lots do |t|
      t.references :world, null: false, foreign_key: true, index: false
      t.references :neighbourhood, foreign_key: true
      t.references :lot_type, foreign_key: true
      t.string :name, null: false
      t.string :size
      t.string :building
      t.boolean :hidden, null: false, default: false
      t.boolean :editable, null: false, default: true
      t.timestamps
      t.index %i[world_id name], unique: true
    end

    # Each save's own copy of the lots
    create_table :save_lots do |t|
      t.references :game_save, null: false, foreign_key: true, index: false
      t.references :lot, null: false, foreign_key: true
      t.references :lot_type, foreign_key: true
      t.string :name, null: false
      t.string :build_status, null: false, default: "not_started"
      t.integer :value
      t.text :notes
      t.timestamps
      t.index %i[game_save_id lot_id], unique: true
    end
  end
end
