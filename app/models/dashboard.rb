# The numbers on the dashboard for one save. Not a database table.
class Dashboard
  # How many rows a list shows before the rest are grouped as "Other"
  MAX_ROWS = 6

  # Lists that can be cut short on the dashboard, each with a pop-up for the whole list:
  # { key in the link => [ pop-up title, method, what the rows are, bar color ] }
  BREAKDOWNS = {
    "life-states" => [ "Sims by life state", :sims_by_life_state, "life states", "green" ],
    "traits" => [ "Most common traits", :sims_by_trait, "traits", "pink" ],
    "skills" => [ "Most-learned skills", :sims_by_skill, "skills", "blue" ],
    "ideals" => [ "Dynasties by ideal", :dynasties_by_ideal, "ideals", "purple" ],
    "careers" => [ "Sims by career track", :sims_by_career, "career tracks", "teal" ],
    "degrees" => [ "Students by degree", :sims_by_degree, "degrees", "blue" ],
    "community-lot-types" => [ "Community lots by type", :community_lots_by_type, "lot types", "purple" ],
    "residential-lot-types" => [ "Residential lots by type", :residential_lots_by_type, "lot types", "green" ],
    "builds" => [ "Builds completed per world", :builds_by_world, "worlds", "green" ],
    "lot-values" => [ "Average lot value per world", :average_value_by_world, "worlds", "teal" ]
  }.freeze

  WEALTH_BRACKETS = {
    "Under §50k" => ...50_000,
    "§50k–99k" => 50_000...100_000,
    "§100k–249k" => 100_000...250_000,
    "§250k and above" => 250_000..
  }.freeze

  attr_reader :game_save

  def initialize(game_save)
    @game_save = game_save
  end

  def sims = game_save.sims
  def households = game_save.households
  def save_lots = game_save.save_lots

  def sim_count = @sim_count ||= sims.count
  def household_count = @household_count ||= households.count
  def lot_count = @lot_count ||= save_lots.count

  def blank?
    sim_count.zero? && household_count.zero?
  end

  # The whole list behind a card, with nothing grouped as "Other"
  def full(key)
    @full ||= {}
    @full[key] ||= public_send(BREAKDOWNS.fetch(key)[1], all: true)
  end

  # Whether the card leaves anything out, so it needs a "Show all" link
  def cut_short?(key) = full(key).size > public_send(BREAKDOWNS.fetch(key)[1]).size

  # Getting started

  def first_steps
    @first_steps ||= {
      save: true,
      sim: sim_count.positive?,
      household: household_count.positive?,
      home: households.on_a_lot.exists?
    }
  end

  # How many of each are waiting for something. The card hides the ones with none.
  # Households without a lot aren't here, because townies are meant to be that way.

  def to_sort_out
    missing_mods = game_save.user.mods.required_in(game_save).not_installed.count
    headless = game_save.dynasties.where.not(id: DynastyMembership.role_head.select(:dynasty_id)).count
    { sims: sims.without_household.count, mods: missing_mods, clubs: game_save.clubs.where(leader_id: nil).count, dynasties: headless }
  end

  def housed_count = @housed_count ||= households.on_a_lot.count
  def sims_in_clubs = ClubMembership.where(club: game_save.clubs).distinct.count(:sim_id)

  # Population

  def sims_by_age
    counts = sims.group(:age).count
    Sim.ages.keys.map { |age| [ age.humanize, counts.fetch(age, 0) ] }
  end

  def sims_by_life_state(all: false)
    top_rows(sims.group(:life_state).count, other: "Other life states", all: all)
  end

  # Households

  def households_by_type
    rows = Household::TYPES.map { |type, name| [ name, households.of_type(type).count ] }
    untyped = household_count - rows.sum(&:last)
    untyped.positive? ? rows + [ [ "No Sims yet", untyped ] ] : rows
  end

  def households_by_wealth
    rows = WEALTH_BRACKETS.map { |name, range| [ name, households.where(funds: range).count ] }
    unknown = households.where(funds: nil).count
    unknown.positive? ? rows + [ [ "Funds not set", unknown ] ] : rows
  end

  def richest_households
    households.where("funds > 0").order(funds: :desc).by_name.limit(5)
  end

  # Dynasties and clubs

  def largest_dynasties
    game_save.dynasties.sorted("largest").includes(dynasty_memberships: :sim).limit(5)
  end

  # [ ideal, how many dynasties have it ], the most common first. Each dynasty can have several, so there's no "Other" row.
  def dynasties_by_ideal(all: false)
    @ideal_counts ||= game_save.dynasties.pluck(:ideals).flatten.tally.sort_by { |ideal, count| [ -count, ideal ] }
    all ? @ideal_counts : @ideal_counts.first(MAX_ROWS)
  end

  def largest_clubs
    game_save.clubs.sorted("largest").includes(:club_memberships).limit(5)
  end

  # Sims

  def grown_up_count = @grown_up_count ||= sims.grown_up.count
  def couple_count = sims.grown_up.with_partner(Sim::COUPLE_TYPES).count
  def single_count = sims.grown_up.single.count

  def sims_by_pronouns
    counts = sims.group(:pronouns).count
    listed = Sim::PRONOUNS.map { |pronouns| [ pronouns, counts.fetch(pronouns, 0) ] }
    listed + [ [ "Other or not set", sim_count - listed.sum(&:last) ] ]
  end

  def student_count(status) = sims.where(university_status: status).count

  # Enrolled and graduated Sims
  def sims_by_degree(all: false)
    counts = sims.where.not(university_status: "not_enrolled").left_joins(:degree).group("degrees.name").count
    top_rows(counts.transform_keys { |name| name || "Degree not set" }, other: "Other degrees", all: all)
  end

  def sims_by_university
    counts = sims.where.not(university_status: "not_enrolled").group(:university).count
    counts.map { |school, count| [ Sim::UNIVERSITIES[school] || "School not set", count ] }.sort_by { |name, count| [ -count, name ] }
  end

  def sims_by_career(all: false)
    counts = sims.left_joins(:career).group("careers.name").count
    top_rows(counts.transform_keys { |name| name || "No career" }, other: "Other careers", all: all)
  end

  # Traits, skills and activities. Each Sim can have several traits and skills, so there's no "Other" row.

  # Personality/CAS traits only, since reward traits mostly come from aspirations
  def sims_by_trait(all: false)
    counts = SimTrait.joins(:trait).where(sim: sims, traits: { kind: Trait::CAS_KINDS }).group("traits.name").count
    ranked(counts, all)
  end

  def sims_by_skill(all: false)
    ranked(SimSkill.joins(:skill).where(sim: sims).group("skills.name").count, all)
  end

  def maxed_skill_count
    SimSkill.joins(:skill).where(sim: sims).where("sim_skills.level >= skills.max_level").distinct.count(:sim_id)
  end

  def young_count = @young_count ||= sims.where(age: %w[child teen]).count

  # Children and teens, including those without an activity
  def young_sims_by_activity
    counts = sims.where(age: %w[child teen]).left_joins(:school_activity).group("careers.name").count
    counts.transform_keys { |name| name || "No activity" }.sort_by { |name, count| [ -count, name ] }
  end

  # Relationships and businesses

  # [ Sim, how many relationships they have ], from either side of each pair
  def most_connected_sims
    pairs = Relationship.where(sim: sims).pluck(:sim_id, :other_sim_id).flatten.tally
    top = pairs.sort_by { |id, count| -count }.first(5)
    found = Sim.where(id: top.map(&:first)).index_by(&:id)
    top.map { |id, count| [ found[id], count ] }.sort_by { |sim, count| [ -count, sim.name ] }
  end

  def small_businesses
    SmallBusiness.where(game_save: game_save).includes(:owner).by_name
  end

  # Worlds and lots

  def residential_count = lot_types.sum { |type, count| type.residential? ? count : 0 }
  def community_count = lot_types.sum { |type, count| type.residential? ? 0 : count }
  def occupied_count = @occupied_count ||= households.on_a_lot.distinct.count(:save_lot_id)
  def unoccupied_count = residential_count - occupied_count

  def units = Unit.where(save_lot: save_lots)
  def unit_count = @unit_count ||= units.count
  def occupied_unit_count = @occupied_unit_count ||= households.where(unit: units).distinct.count(:unit_id)
  def rental_count = save_lots.rentals.count
  def ownerless_rental_count = save_lots.rentals.where(owner_id: nil).count

  def residential_lots_by_type(all: false) = lots_by_type(residential: true, all: all)
  def community_lots_by_type(all: false) = lots_by_type(residential: false, all: all)

  # [ world name, completed builds, lots that can be built on ] for worlds with a completed build
  def builds_by_world(all: false)
    completed = save_lots.completed.joins(lot: :world).group("worlds.name").count
    totals = save_lots.joins(lot: :world).where(lots: { editable: true }).group("worlds.name").count

    completed.map { |world, count| [ world, count, totals[world] ] }
             .sort_by { |world, count, total| [ -count.fdiv(total), world ] }
             .then { |rows| all ? rows : rows.first(MAX_ROWS) }
  end

  def average_value_by_world(all: false)
    averages = save_lots.where.not(value: nil).joins(lot: :world).group("worlds.name").average(:value)
    averages.map { |world, value| [ world, value.round ] }.sort_by { |world, value| [ -value, world ] }.then { |rows| all ? rows : rows.first(MAX_ROWS) }
  end

  private

  def ranked(counts, all)
    rows = counts.sort_by { |name, count| [ -count, name ] }
    all ? rows : rows.first(MAX_ROWS)
  end

  # { LotType => how many lots have it }
  def lot_types
    @lot_types ||= begin
      counts = save_lots.where.not(lot_type_id: nil).group(:lot_type_id).count
      LotType.where(id: counts.keys).to_h { |type| [ type, counts[type.id] ] }
    end
  end

  def lots_by_type(residential:, all:)
    matching = lot_types.select { |type, _| type.residential? == residential }
    top_rows(matching.transform_keys(&:name), other: "Other lot types", all: all)
  end

  # The biggest groups first, with the smallest ones added together.
  def top_rows(counts, other:, all: false)
    rows = counts.sort_by { |name, count| [ -count, name ] }
    return rows if all || rows.size <= MAX_ROWS + 1

    rows.first(MAX_ROWS) + [ [ other, rows.drop(MAX_ROWS).sum(&:last) ] ]
  end
end
