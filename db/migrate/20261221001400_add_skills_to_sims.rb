# Skills get the ages that can learn them and their top level, and Sims get their skills with a level each
class AddSkillsToSims < ActiveRecord::Migration[8.1]
  def change
    change_table :skills, bulk: true do |t|
      t.string :ages, array: true, null: false, default: []
      t.integer :max_level, null: false, default: 10
    end

    create_table :sim_skills do |t|
      t.references :sim, null: false, foreign_key: { on_delete: :cascade }, index: false
      t.references :skill, null: false, foreign_key: true
      t.integer :level, null: false
      t.timestamps
    end
    add_index :sim_skills, %i[sim_id skill_id], unique: true
  end
end
