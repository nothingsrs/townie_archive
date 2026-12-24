# The numbers on the dashboard for one save. Not a database table.
class Dashboard
  # How many rows a list shows before the rest are grouped as "Other"
  MAX_ROWS = 6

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
    { sims: sims.without_household.count, mods: missing_mods }
  end

  def housed_count = @housed_count ||= households.on_a_lot.count
  def sims_in_clubs = ClubMembership.where(club: game_save.clubs).distinct.count(:sim_id)

  # Population

  def sims_by_age
    counts = sims.group(:age).count
    Sim.ages.keys.map { |age| [ age.humanize, counts.fetch(age, 0) ] }
  end

  def sims_by_life_state
    top_rows(sims.group(:life_state).count, other: "Other life states")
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

  # [ ideal, how many dynasties have it ], the most common first
  def dynasties_by_ideal
    @dynasties_by_ideal ||= game_save.dynasties.pluck(:ideals).flatten.tally.sort_by { |ideal, count| [ -count, ideal ] }
  end

  def largest_clubs
    game_save.clubs.sorted("largest").includes(:club_memberships).limit(5)
  end

  # Sims

  def grown_up_count = @grown_up_count ||= sims.grown_up.count
  def couple_count = sims.grown_up.where(relationship_status: %w[married partnered]).count
  def single_count = sims.grown_up.single.count

  def sims_by_pronouns
    counts = sims.group(:pronouns).count
    listed = Sim::PRONOUNS.map { |pronouns| [ pronouns, counts.fetch(pronouns, 0) ] }
    listed + [ [ "Other or not set", sim_count - listed.sum(&:last) ] ]
  end

  def student_count(status) = sims.where(university_status: status).count

  # Enrolled and graduated Sims
  def sims_by_degree
    counts = sims.where.not(university_status: "not_enrolled").left_joins(:degree).group("degrees.name").count
    top_rows(counts.transform_keys { |name| name || "Degree not set" }, other: "Other degrees")
  end

  def sims_by_university
    counts = sims.where.not(university_status: "not_enrolled").group(:university).count
    counts.map { |school, count| [ Sim::UNIVERSITIES[school] || "School not set", count ] }.sort_by { |name, count| [ -count, name ] }
  end

  def sims_by_career
    counts = sims.left_joins(:career).group("careers.name").count
    top_rows(counts.transform_keys { |name| name || "No career" }, other: "Other careers")
  end

  # Worlds and lots

  def residential_count = lot_types.sum { |type, count| type.residential? ? count : 0 }
  def community_count = lot_types.sum { |type, count| type.residential? ? 0 : count }
  def occupied_count = @occupied_count ||= households.on_a_lot.distinct.count(:save_lot_id)
  def unoccupied_count = residential_count - occupied_count

  def residential_lots_by_type = lots_by_type(residential: true)
  def community_lots_by_type = lots_by_type(residential: false)

  # [ world name, completed builds, lots that can be built on ] for worlds with a completed build
  def builds_by_world
    completed = save_lots.completed.joins(lot: :world).group("worlds.name").count
    totals = save_lots.joins(lot: :world).where(lots: { editable: true }).group("worlds.name").count

    completed.map { |world, count| [ world, count, totals[world] ] }
             .sort_by { |world, count, total| [ -count.fdiv(total), world ] }
             .first(MAX_ROWS)
  end

  def average_value_by_world
    averages = save_lots.where.not(value: nil).joins(lot: :world).group("worlds.name").average(:value)
    averages.map { |world, value| [ world, value.round ] }.sort_by { |world, value| [ -value, world ] }.first(MAX_ROWS)
  end

  private

  # { LotType => how many lots have it }
  def lot_types
    @lot_types ||= begin
      counts = save_lots.where.not(lot_type_id: nil).group(:lot_type_id).count
      LotType.where(id: counts.keys).to_h { |type| [ type, counts[type.id] ] }
    end
  end

  def lots_by_type(residential:)
    matching = lot_types.select { |type, _| type.residential? == residential }
    top_rows(matching.transform_keys(&:name), other: "Other lot types")
  end

  # The biggest groups first, with the smallest ones added together.
  def top_rows(counts, other:)
    rows = counts.sort_by { |name, count| [ -count, name ] }
    return rows if rows.size <= MAX_ROWS + 1

    rows.first(MAX_ROWS) + [ [ other, rows.drop(MAX_ROWS).sum(&:last) ] ]
  end
end
