# How many times the landing page has been visited. It's one row with one number, so there's nothing about who visited.
class VisitorCount < ApplicationRecord
  ONLY_ROW = 1

  def self.current = find_by(id: ONLY_ROW) || new(started_on: Date.current)

  # Adds one visit and returns the new total. The database does the adding, so two visits at once both count.
  def self.add
    upsert({ id: ONLY_ROW, visits: 1 }, on_duplicate: Arel.sql("visits = visitor_counts.visits + 1"))
    current.visits
  end
end
