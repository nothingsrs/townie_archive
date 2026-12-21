class AddPasswordChangedAtToUsers < ActiveRecord::Migration[8.1]
  def change
    # Empty for accounts whose password hasn't changed since this was added
    add_column :users, :password_changed_at, :datetime
  end
end
