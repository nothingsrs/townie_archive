module GameSavesHelper
  # "Started in Spring, 142 Sims"
  def save_note(game_save)
    season = "Started in #{season_name(game_save.starting_season)}" if game_save.starting_season.present?
    [ season, pluralize(game_save.sims.count, "Sim") ].compact.join(", ")
  end

  # [ part, name, what's in it ] for the Duplicate pop-up
  def copy_options(game_save)
    [
      [ "sims", "Sims", "#{pluralize(game_save.sims.count, "Sim")} and their small businesses" ],
      [ "households", "Households", "#{pluralize(game_save.households.count, "household")} and their pets" ],
      [ "lots", "Lots and worlds", "Your lot names, types, builds, values, units and owners" ],
      [ "clubs", "Clubs", pluralize(game_save.clubs.count, "club") ],
      [ "dynasties", "Dynasties", pluralize(game_save.dynasties.count, "dynasty") ],
      [ "mods", "Mods & CC", "What this save needs, and what's attached. The library itself is shared." ]
    ]
  end

  # "142 Sims, 18 households, 6 clubs and 3 dynasties", leaving out what it doesn't have
  def save_contents(game_save)
    { "Sim" => game_save.sims, "household" => game_save.households, "club" => game_save.clubs, "dynasty" => game_save.dynasties }
      .filter_map { |name, records| pluralize(records.count, name) if records.any? }.to_sentence
  end
end
