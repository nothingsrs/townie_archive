class CreatePhotos < ActiveRecord::Migration[8.1]
  def change
    create_table :photos do |t|
      t.references :game_save, null: false, foreign_key: true
      t.references :record, null: false, polymorphic: true, index: { unique: true }
      t.string :caption
      t.timestamps
    end
  end
end
