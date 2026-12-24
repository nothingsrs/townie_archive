class AddHonorsToSims < ActiveRecord::Migration[8.1]
  def change
    add_column :sims, :honors, :boolean, null: false, default: false
  end
end
