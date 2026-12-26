# One row with one number: how many times the landing page has been visited. Nothing about who visited.
class CreateVisitorCounts < ActiveRecord::Migration[8.1]
  def change
    create_table :visitor_counts do |t|
      t.bigint :visits, default: 0, null: false
      t.date :started_on, default: -> { "CURRENT_DATE" }, null: false
    end
  end
end
