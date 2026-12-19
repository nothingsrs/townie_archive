class AddSayAutumnToUsers < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :say_autumn, :boolean, null: false, default: false
  end
end
