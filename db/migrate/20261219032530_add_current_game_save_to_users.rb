class AddCurrentGameSaveToUsers < ActiveRecord::Migration[8.1]
  def change
    add_reference :users, :current_game_save,
                  foreign_key: { to_table: :game_saves, on_delete: :nullify }
  end
end
