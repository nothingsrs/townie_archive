class CreateSims < ActiveRecord::Migration[8.1]
  def change
    # Shared game data: the same for every player
    create_table :careers do |t|
      t.string :name, null: false, index: { unique: true }
      t.string :kind, null: false
      t.string :pack, null: false
      t.integer :position, null: false, default: 0
      t.timestamps
    end

    create_table :aspirations do |t|
      t.string :name, null: false, index: { unique: true }
      t.string :category, null: false
      t.string :age, null: false
      t.string :pack, null: false
      t.timestamps
    end

    create_table :sims do |t|
      t.references :game_save, null: false, foreign_key: true
      # Empty means no household. Deleting a household keeps its Sims.
      t.references :household, foreign_key: { on_delete: :nullify }
      t.references :career, foreign_key: true
      t.references :aspiration, foreign_key: true
      t.string :first_name, null: false
      t.string :last_name
      t.string :pronouns
      t.string :age, null: false, default: "young_adult"
      t.string :life_state, null: false, default: "Sim"
      t.string :relationship_status, null: false, default: "single"
      t.string :occupation
      t.string :gallery_url
      t.text :notes
      t.timestamps
    end
  end
end
