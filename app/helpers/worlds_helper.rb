module WorldsHelper
  PACK_GROUPS = {
    "base_game" => "Base game",
    "expansion" => "Expansion packs",
    "game_pack" => "Game packs"
  }.freeze

  def build_status_options
    SaveLot.build_statuses.keys.map { |status| [ status.humanize, status ] }
  end

  # Lots grouped under their neighborhood, in map order, with hidden lots last.
  def lots_by_neighborhood(world, save_lots)
    groups = save_lots.group_by(&:neighbourhood)
    sections = world.neighbourhoods.filter_map { |place| [ place.name, groups[place] ] if groups[place] }
    sections << [ "Hidden lots", groups[nil] ] if groups[nil]
    sections
  end
end
