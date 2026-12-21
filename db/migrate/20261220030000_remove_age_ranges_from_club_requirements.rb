# Ages now match the game, which has single ages instead of ranges.
# Each range becomes the ages it stood for.
class RemoveAgeRangesFromClubRequirements < ActiveRecord::Migration[8.1]
  RANGES = {
    "Teen and older" => [ "Teen", "Young adult", "Adult", "Elder" ],
    "Young adult and older" => [ "Young adult", "Adult", "Elder" ]
  }.freeze

  def up
    RANGES.each do |range, ages|
      ages.each do |age|
        execute <<~SQL
          INSERT INTO club_requirements (club_id, kind, value, created_at, updated_at)
          SELECT club_id, kind, #{quote(age)}, created_at, updated_at
          FROM club_requirements WHERE kind = 'age' AND value = #{quote(range)}
        SQL
      end

      execute "DELETE FROM club_requirements WHERE kind = 'age' AND value = #{quote(range)}"
    end
  end

  def down
    # The single ages are still valid, so there's nothing to undo
  end
end
