class AddPackTypeToWorlds < ActiveRecord::Migration[8.1]
  def change
    add_column :worlds, :pack_type, :string, null: false, default: "base_game"
  end
end
