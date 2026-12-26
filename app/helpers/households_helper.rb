module HouseholdsHelper
  # Free lots and units, grouped by world for the Lot menu. "except" leaves out one lot.
  def home_choices(household, except: nil)
    place = { lot: %i[world neighbourhood] }
    lots = household.game_save.save_lots.open_to(household).where.not(id: except).includes(place)
    units = Unit.open_to(household).where.not(save_lot_id: except).includes(save_lot: place)

    homes = lots.map { |save_lot| [ save_lot, nil ] } + units.map { |unit| [ unit.save_lot, unit ] }

    homes.sort_by { |save_lot, unit| [ save_lot.world.name, save_lot.name, unit&.id || 0 ] }
         .group_by { |save_lot, _| save_lot.world.name }
         .transform_values { |group| group.map { |save_lot, unit| home_option(save_lot, unit) } }
         .to_a
  end

  # "Sungai Point, Unit 1", or just the lot's name
  def home_name(household)
    [ household.save_lot.name, household.unit&.name ].compact.join(", ")
  end

  # Shortens big totals for the stat cards: §1.24M
  def short_simoleons(amount)
    return simoleons(amount) if amount < 1_000_000

    "§#{number_to_human(amount, precision: 3, format: "%n%u", units: { million: "M", billion: "B" })}"
  end

  def pet_count(household)
    household.pets.empty? ? "No pets" : pluralize(household.pets.size, "pet")
  end

  # "3 Sims, 1 pet"
  def member_summary(household)
    sims = household.sims.size
    pets = household.pets.size

    [ sims.zero? ? "No Sims" : pluralize(sims, "Sim"), (pluralize(pets, "pet") if pets.positive?) ].compact.join(", ")
  end

  def household_type_name(household)
    Household::TYPES.fetch(household.household_type, "No Sims yet")
  end

  TYPE_CHIPS = { "single" => "chip-yellow", "small" => "chip-green", "large" => "chip-pink", "roommates" => "chip-purple" }.freeze

  def household_type_chip(household) = TYPE_CHIPS[household.household_type]

  def species_options
    Pet.species.keys.map { |species| [ species.humanize, species ] }
  end

  private

  # "Crick Cabana (Foundry Cove · 20×15)" or "Sungai Point, Unit 3 (Koh Sahpa · 30×20)"
  def home_option(save_lot, unit)
    name = [ save_lot.name, unit&.name ].compact.join(", ")
    [ "#{name} (#{lot_location(save_lot)})", unit ? "unit-#{unit.id}" : "lot-#{save_lot.id}" ]
  end
end
