# Personality/CAS traits that can't be combined, such as Good and Evil
class AddConflictsToTraits < ActiveRecord::Migration[8.1]
  def change
    add_column :traits, :conflicts, :string, array: true, null: false, default: []
  end
end
