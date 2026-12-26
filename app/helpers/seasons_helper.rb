module SeasonsHelper
  def season_name(season)
    return if season.blank?
    return "Autumn" if season == "fall" && Current.user&.say_autumn?

    season.humanize
  end
end
