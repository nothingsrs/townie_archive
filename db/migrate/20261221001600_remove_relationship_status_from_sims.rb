# Relationship status now comes from each Sim's relationships, so the typed-in one goes.
class RemoveRelationshipStatusFromSims < ActiveRecord::Migration[8.1]
  def change
    remove_column :sims, :relationship_status, :string, null: false, default: "single"
  end
end
