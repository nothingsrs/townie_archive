class CreateMods < ActiveRecord::Migration[8.1]
  def change
    # The library belongs to the player, because every save shares one Mods folder in the game
    create_table :mods do |t|
      t.references :user, null: false, foreign_key: true
      t.string :name, null: false
      t.string :kind, null: false, default: "cc"
      t.string :category, null: false
      t.string :url
      t.string :source # worked out from the link
      t.boolean :installed, null: false, default: false
      t.text :notes
      t.timestamps
    end

    # Which entries each save can't do without
    create_table :mod_requirements do |t|
      t.references :mod, null: false, foreign_key: { on_delete: :cascade }, index: false
      t.references :game_save, null: false, foreign_key: { on_delete: :cascade }
      t.timestamps
      t.index %i[mod_id game_save_id], unique: true
    end
  end
end
