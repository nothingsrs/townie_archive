# The count started on the evening of December 25 in Vancouver, when it was already the 26th in UTC
class CorrectVisitorCountStart < ActiveRecord::Migration[8.1]
  def up = execute("UPDATE visitor_counts SET started_on = '2026-12-25' WHERE started_on = '2026-12-26'")
  def down = nil
end
