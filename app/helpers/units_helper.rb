module UnitsHelper
  # Households without a home come first, since they're the likeliest to move in.
  def resident_options(game_save, selected)
    homeless, housed = game_save.households.by_name.includes(:save_lot, :unit).partition { |household| household.save_lot.nil? }

    groups = {
      "Without a home" => homeless.map { |household| [ household.name, household.id ] },
      "Living somewhere already" => housed.map { |household| [ "#{household.name} (#{home_name(household)})", household.id ] }
    }

    grouped_options_for_select(groups.reject { |_, options| options.empty? }, selected.presence&.to_i)
  end

  # "3 stars" for the Unit rating menu
  def rating_options
    Unit::RATINGS.map { |stars| [ pluralize(stars, "star"), stars ] }
  end

  # Five stars, with the unit's rating filled in
  def unit_rating(unit)
    return unless unit.rating

    empty = tag.span("★" * (Unit::RATINGS.max - unit.rating), class: "star-empty")
    tag.span safe_join([ "★" * unit.rating, empty ]), class: "stars", role: "img", aria: { label: "Rated #{unit.rating} out of #{Unit::RATINGS.max} stars" }
  end

  # "Worth §48,000 · §65 rent a day · 7-day lease", leaving out what isn't filled in
  def unit_terms(unit)
    [
      ("Worth #{simoleons(unit.value)}" if unit.value),
      ("#{simoleons(unit.rent_per_day)} rent a day" if unit.rent_per_day),
      ("#{unit.lease_days}-day lease" if unit.lease_days)
    ].compact.join(" · ").presence
  end
end
