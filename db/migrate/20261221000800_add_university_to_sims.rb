class AddUniversityToSims < ActiveRecord::Migration[8.1]
  def change
    create_table :degrees do |t|
      t.string :name, null: false, index: { unique: true }
      t.string :distinguished_at, array: true, null: false, default: [] # the schools where it's a distinguished degree
      t.integer :position, null: false, default: 0
      t.timestamps
    end

    add_column :sims, :university_status, :string, null: false, default: "not_enrolled"
    add_column :sims, :university, :string
    add_reference :sims, :degree, foreign_key: true
    add_column :sims, :distinguished, :boolean, null: false, default: false
  end
end
