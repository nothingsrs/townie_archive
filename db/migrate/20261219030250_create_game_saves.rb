class CreateGameSaves < ActiveRecord::Migration[8.1]
  def change
    create_table :game_saves do |t|
      t.references :user, null: false, foreign_key: true
      t.string :name, null: false
      t.string :starting_season
      t.text :notes

      t.timestamps
    end
  end
end
