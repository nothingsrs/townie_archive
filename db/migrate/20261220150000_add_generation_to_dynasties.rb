class AddGenerationToDynasties < ActiveRecord::Migration[8.1]
  def up
    add_column :dynasties, :generation, :integer, null: false, default: 1

    # Keep the number each dynasty showed before: the highest among its members' households
    execute <<~SQL
      UPDATE dynasties SET generation = highest.generation
      FROM (
        SELECT dynasty_memberships.dynasty_id, MAX(households.generation) AS generation
        FROM dynasty_memberships
        JOIN sims ON sims.id = dynasty_memberships.sim_id
        JOIN households ON households.id = sims.household_id
        GROUP BY dynasty_memberships.dynasty_id
      ) AS highest
      WHERE highest.dynasty_id = dynasties.id
    SQL
  end

  def down
    remove_column :dynasties, :generation
  end
end
