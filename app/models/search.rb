# Looks for a name across the open save, the player's library and the worlds. Not a database table.
class Search
  LIMIT = 5 # for each kind, before "See all"
  MIN_LENGTH = 2

  Group = Data.define(:kind, :records, :more)

  attr_reader :words

  def initialize(game_save, words)
    @game_save = game_save
    @words = words.to_s.squish.first(100)
  end

  def ready? = words.length >= MIN_LENGTH

  # Only the kinds that have a match
  def groups
    return [] unless ready?

    @groups ||= [
      group(:sims, @game_save.sims.matching(q: words).with_photos.includes(:household), "CONCAT_WS(' ', sims.first_name, sims.last_name)"),
      group(:households, @game_save.households.matching(q: words).includes(:sims, :pets, save_lot: { lot: :world }), "households.name"),
      group(:lots, named(@game_save.save_lots).includes(:lot_type, lot: :world), "save_lots.name"),
      group(:clubs, @game_save.clubs.matching(q: words).includes(:club_memberships), "clubs.name"),
      group(:dynasties, @game_save.dynasties.matching(q: words).includes(:dynasty_memberships), "dynasties.name"),
      group(:small_businesses, named(@game_save.small_businesses).includes(:owner), "small_businesses.name"),
      group(:mods, @game_save.user.mods.matching({ q: words }, @game_save), "mods.name"),
      group(:worlds, named(World.all), "worlds.name")
    ].reject { |group| group.records.empty? }
  end

  private

  def pattern = ActiveRecord::Base.sanitize_sql_like(words)

  def named(records)
    records.where(records.klass.arel_table[:name].matches("%#{pattern}%"))
  end

  # Names that start with the words come first, then everything else from A to Z
  def group(kind, records, name)
    order = ActiveRecord::Base.sanitize_sql_array([ "#{name} ILIKE ? DESC, LOWER(#{name})", "#{pattern}%" ])
    found = records.reorder(Arel.sql(order)).limit(LIMIT + 1).to_a

    Group.new(kind: kind, records: found.first(LIMIT), more: found.size > LIMIT)
  end
end
