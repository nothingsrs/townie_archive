# Logins from other services, like Discord. An account can have one of each.
class CreateIdentities < ActiveRecord::Migration[8.1]
  def change
    create_table :identities do |t|
      t.references :user, null: false, foreign_key: true
      t.string :provider, null: false
      t.string :uid, null: false
      t.timestamps
    end
    add_index :identities, %i[provider uid], unique: true
    add_index :identities, %i[user_id provider], unique: true

    # False for accounts made with Discord until the player chooses a password
    add_column :users, :password_set, :boolean, null: false, default: true
  end
end
