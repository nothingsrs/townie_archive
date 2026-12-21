class AddDetailsToUnits < ActiveRecord::Migration[8.1]
  def change
    # All optional, the way a unit's Tenant Agreement shows them in the game
    change_table :units, bulk: true do |t|
      t.integer :value
      t.integer :rent_per_day
      t.integer :lease_days
      t.integer :rating
      t.string :rules, array: true, null: false, default: []
    end
  end
end
