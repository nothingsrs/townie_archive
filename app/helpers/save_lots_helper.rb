module SaveLotsHelper
  # The order of the groups in the Lot type menu
  LOT_TYPE_CATEGORIES = [
    "Housing", "Special venues", "Food, shops and services",
    "Parks and community", "World-specific", "Pack venues"
  ].freeze

  def lot_type_options(selected)
    groups = LotType.order(:name).group_by(&:category)
                    .sort_by { |category, _| LOT_TYPE_CATEGORIES.index(category) || LOT_TYPE_CATEGORIES.size }
                    .map { |category, types| [ category, types.map { |type| [ type.name, type.id ] } ] }

    grouped_options_for_select(groups, selected)
  end

  def simoleons(amount)
    number_to_currency(amount, unit: "§", precision: 0)
  end

  # "Crick Cabana" becomes "CC"
  def initials(name)
    name.scan(/[[:alnum:]]+/).first(2).map { |word| word.first.upcase }.join
  end

  # "2 of 4 units occupied" for a rental, or the name of the household on an ordinary lot
  def occupancy(save_lot)
    return save_lot.households.first&.name unless save_lot.lot_type&.rental?
    return "No units yet" if save_lot.units.empty?

    "#{save_lot.households.size} of #{pluralize(save_lot.units.size, "unit")} occupied"
  end

  # For the world page: "Occupied · Willow Fen", "Unoccupied", or a rental's units. Other lots don't have anyone living there.
  def occupancy_note(save_lot)
    return occupancy(save_lot) if save_lot.lot_type&.rental?
    return "Occupied · #{occupancy(save_lot)}" if save_lot.households.any?

    "Unoccupied" if save_lot.lot_type&.home?
  end

  # What an empty Owner menu means
  def no_owner_label(save_lot)
    default = save_lot.game_save.default_rental_owner if save_lot.lot_type&.rental?
    default ? "Use the default owner (#{default.name})" : "No owner"
  end

  # "Foundry Cove · 20×15"
  def lot_location(save_lot)
    [ save_lot.neighbourhood&.name || "Hidden lot", save_lot.size ].compact.join(" · ")
  end
end
