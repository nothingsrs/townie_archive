class AddAgesAndSchoolActivities < ActiveRecord::Migration[8.1]
  ACTIVITY_KINDS = [ "School or university activity", "After-school activity", "University activity" ].freeze

  def up
    add_column :careers, :ages, :string, array: true, null: false, default: []
    add_reference :sims, :school_activity, foreign_key: { to_table: :careers }

    # Activities used to be chosen as a career. Move them to their own column.
    kinds = ACTIVITY_KINDS.map { |kind| connection.quote(kind) }.join(", ")
    execute <<~SQL
      UPDATE sims SET school_activity_id = career_id, career_id = NULL
      WHERE career_id IN (SELECT id FROM careers WHERE kind IN (#{kinds}))
    SQL
  end

  def down
    execute "UPDATE sims SET career_id = school_activity_id WHERE school_activity_id IS NOT NULL AND career_id IS NULL"
    remove_reference :sims, :school_activity
    remove_column :careers, :ages
  end
end
