class AddBackupToImports < ActiveRecord::Migration[8.1]
  def change
    remove_column :imports, :left_out, :string, array: true, null: false, default: []

    # The tabs only an export has, such as Lots and Clubs
    add_column :imports, :backup, :jsonb, null: false, default: {}
  end
end
