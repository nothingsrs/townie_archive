class AddCreatorToMods < ActiveRecord::Migration[8.1]
  def change
    add_column :mods, :creator, :string
  end
end
