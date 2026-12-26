# Works out what an import will add to a save, and what needs checking first. Not a database table.
# Nothing is saved until save! is called.
class ImportPlan
  include Values
  include Backup
  include Details

  ADD_ANYWAY = "Add anyway"
  REPLACE = "Use the imported version"

  # A new household and where it will live, or a new Sim or pet and its household
  Home = Struct.new(:record, :save_lot, :unit_name) do
    def id = record.id
  end
  Member = Struct.new(:record, :home, :id)

  attr_reader :sims, :pets, :problems

  def initialize(import)
    @import = import
    @save = import.game_save
    @homes, @sims, @pets, @problems, @sim_details = [], [], [], [], []
    @shared = {} # problems that several rows can have, by key
    @repeated = Hash.new { |repeated, kind| repeated[kind] = [] } # names that are already in the save

    plan_places
    import.rows_of("households").each { |row| plan_household(row) }
    import.rows_of("sims").each { |row| plan_sim(row) }
    import.rows_of("pets").each { |row| plan_pet(row) }
    plan_backup
    plan_relationships
    report_repeats
  end

  def households = @homes.map(&:record)
  def empty? = additions.values.all?(&:zero?)

  # How much there is of everything, such as { "Sim" => 142, "club" => 3 }
  def additions
    { "Sim" => @sims.size, "household" => @homes.size, "pet" => @pets.size }.merge(backup_additions, details_additions)
  end

  # All or nothing. Sims and pets go in with one query for each thousand, so large imports stay fast.
  def save!
    GameSave.transaction do
      save_places
      @homes.each { |home| save_household(home) }
      insert(Sim, @sims)
      insert(Pet, @pets)
      save_sim_details
      save_backup
    end
  end

  private

  # --- Households ---

  def plan_household(row)
    return if row.blank?

    name = needed(row, "name", "a name") || return
    if existing_households.key?(key_for(name)) && !add_repeats?("households")
      return @repeated["households"] << name
    end

    household = Household.new(
      game_save: @save, name: name, funds: number(row, "funds", 0..Household::MAX_FUNDS, "Funds"),
      generation: number(row, "generation", 1..Household::MAX_GENERATION, "Generation", otherwise: "It will be 1.") || 1,
      roommates: yes?(row, "roommates", "Roommates"), ea_family: yes?(row, "ea_family", "EA family"),
      notes: row["notes"], **Household.look_from(row["look"])
    )
    return unless valid?(row, household)

    home = Home.new(household)
    find_home(row, home) if row["lot"] || row["unit"] || row["world"]
    add_home(home, row["id"])
  end

  def add_home(home, id = nil)
    @homes << home
    homes_by_name[key_for(home.record.name)] ||= home
    homes_by_name[key_for("#{home.record.name} ##{id}")] = home if id
    home
  end

  def find_home(row, home)
    return no_home(row, "Add a lot as well as #{row["world"] ? "the world" : "the unit"}.") unless row["lot"]

    save_lot = find_lot(row["lot"], row["world"])
    return no_home(row, "We couldn't find a lot called “#{row["lot"]}”#{" in #{row["world"]}" if row["world"]}.") unless save_lot

    if save_lot.lot_type&.rental?
      return no_home(row, "#{save_lot.name} is a rental, so it needs a unit.") unless row["unit"]

      spot = [ save_lot.id, key_for(row["unit"]) ]
    elsif row["unit"]
      return no_home(row, "#{save_lot.name} isn't a residential rental in this save, so it can't have units.")
    elsif save_lot.lot_type&.home?
      spot = save_lot.id
    else
      return no_home(row, "#{save_lot.name} isn't a home in this save.")
    end

    return no_home(row, "Someone already lives at #{[ row["unit"], save_lot.name ].compact.join(", ")}.") unless taken_homes.add?(spot)

    home.save_lot, home.unit_name = save_lot, row["unit"]
  end

  def no_home(row, reason)
    add_problem "home.#{row.key}", row.title, "#{reason} The household will be added without a home."
  end

  # By its name in the game first, then by the player's own name for it
  def find_lot(name, world)
    name, world = key_for(name), world && key_for(world)
    lots = save_lots
    lots = lots.select { |save_lot| key_for(save_lot.world.name) == world } if world
    lots.find { |save_lot| key_for(save_lot.lot.name) == name } || lots.find { |save_lot| key_for(save_lot.name) == name }
  end

  def save_lots = @save_lots ||= @save.save_lots.includes(:lot_type, lot: :world).to_a

  # Whole lots are stored as an ID, and units as [ lot ID, name ]
  def taken_homes
    @taken_homes ||= Household.where(game_save: @save).on_a_lot.includes(:unit).map { |household|
      household.unit ? [ household.save_lot_id, key_for(household.unit.name) ] : household.save_lot_id
    }.to_set
  end

  # --- Sims and pets ---

  def plan_sim(row)
    return if row.blank?

    first_name, last_name = sim_name(row)
    return unless first_name
    name = [ first_name, last_name ].compact.join(" ")
    return @repeated["sims"] << name if existing_sims.key?(key_for(name)) && !add_repeats?("sims")

    # An activity typed in the Career column, as older spreadsheets and exports have it, goes where it belongs
    job = choice(row, "career", "Career", careers) || nil
    activity = choice(row, "school_activity", "School activity", activities)
    activity, job = (activity || job), nil if job&.activity?

    sim = Sim.new(
      game_save: @save, first_name: first_name, last_name: last_name, pronouns: row["pronouns"],
      age: choice(row, "age", "Age", ages, otherwise: "It will be Young adult.") || "young_adult",
      life_state: choice(row, "life_state", "Life state", life_states, otherwise: "It will be Sim.") || "Sim",
      career: job, school_activity: activity, occupation: row["occupation"],
      university_status: choice(row, "university_status", "University", university_statuses, otherwise: "It will be Not enrolled.") ||
        (row["university"] || row["degree"] ? "enrolled" : "not_enrolled"),
      university: choice(row, "university", "School", universities), degree: choice(row, "degree", "Degree", degrees),
      distinguished: row["distinguished"] ? yes?(row, "distinguished", "Distinguished") : false,
      honors: row["honors"] ? yes?(row, "honors", "Honors") : false,
      aspiration: choice(row, "aspiration", "Aspiration", aspirations), notes: row["notes"],
      **Sim.look_from(row["look"])
    )
    return unless valid?(row, sim)

    @sims << member = Member.new(sim, home_called(row["household"]))
    plan_details(row, member)
    sims_by_name[key_for(name)] ||= member
    sims_by_name[key_for("#{name} ##{row["id"]}")] = member if row["id"]
  end

  # "First and last name" splits at the first space: "Odessa Van Hartwell" is Odessa, Van Hartwell.
  # If a tab has that column and the separate ones, the separate ones win.
  def sim_name(row)
    first, last = row["full_name"].to_s.split(" ", 2)
    first = row["first_name"] || first || needed(row, "first_name", "a first name")
    [ first, row["last_name"] || last ]
  end

  def plan_pet(row)
    return if row.blank?

    name = needed(row, "name", "a name")
    species = pet_species(row)
    household = needed(row, "household", "a household")
    return unless name && species && household
    if existing_pets.include?([ key_for(household), key_for(name) ]) && !add_repeats?("pets")
      return @repeated["pets"] << name
    end

    pet = Pet.new(name: name, species: species, breed: row["breed"])
    @pets << Member.new(pet, home_called(household)) if valid?(row, pet, except: :household)
  end

  def pet_species(row)
    return choice(row, "species", "Species", species_names, otherwise: "The pet will be skipped.") if row["species"]

    fix = @import.fixes["row.#{row.key}.species"]
    species_names[Import.simplify(fix)] || begin
      add_problem "row.#{row.key}.species", row.title, "Missing a species. It will be skipped.", options: species_names.values.map(&:humanize)
      nil
    end
  end

  # A household from this import, one that's already in the save, or a new one with just a name.
  # Exports write "Willow Fen #12" when two share a name. Without its ID, we go by the name.
  def home_called(name)
    return unless name

    look_up(name, homes_by_name, existing_households) || add_home(Home.new(Household.new(game_save: @save, name: name.first(100))))
  end

  def sim_called(name) = look_up(name, sims_by_name, existing_sims)

  # Searches this import first, then the save
  def look_up(name, new_ones, existing)
    [ key_for(name), key_for(name.sub(/ #\d+\z/, "")) ].each do |key|
      found = new_ones[key] || existing[key]
      return found if found
    end
    nil
  end

  def homes_by_name = @homes_by_name ||= {}
  def sims_by_name = @sims_by_name ||= {}
  def existing_households = @existing_households ||= Household.where(game_save: @save).order(id: :desc).to_h { |household| [ key_for(household.name), household ] }
  def existing_sims = @existing_sims ||= Sim.where(game_save: @save).order(id: :desc).to_h { |sim| [ key_for(sim.name), sim ] }
  def existing_pets = @existing_pets ||= Pet.where(household: Household.where(game_save: @save)).includes(:household).map { |pet| [ key_for(pet.household.name), key_for(pet.name) ] }.to_set

  # --- Problems ---

  REPEATS = {
    "lots" => [ "Lots", REPLACE, "been changed in this save", "stay as they are" ],
    "households" => [ "Households", ADD_ANYWAY, "in this save", "stay as they are, and new Sims and pets can still join" ],
    "sims" => [ "Sims", ADD_ANYWAY, "in this save", "be skipped" ],
    "pets" => [ "Pets", ADD_ANYWAY, "in this save", "be skipped" ],
    "businesses" => [ "Small businesses", ADD_ANYWAY, "in this save", "be skipped" ],
    "clubs" => [ "Clubs", ADD_ANYWAY, "in this save", "stay as they are" ],
    "dynasties" => [ "Dynasties", ADD_ANYWAY, "in this save", "stay as they are" ]
  }.freeze
  private_constant :REPEATS

  def add_repeats?(kind) = @import.fixes["repeat.#{kind}"] == REPEATS[kind][1]

  def report_repeats
    reports = REPEATS.filter_map do |kind, (title, answer, where, outcome)|
      names = @repeated[kind]
      next if names.empty?

      listed = names.first(3).map { |name| "“#{name}”" }
      listed << "#{names.size - 3} more" if names.size > 3
      ImportProblem.new(key: "repeat.#{kind}", title: title, options: [ answer ], rows: names,
                        text: "Already #{where}: #{listed.to_sentence}. They'll #{outcome}.")
    end

    @problems.unshift(*reports)
  end

  # --- Saving ---

  def save_household(home)
    if home.unit_name
      unit = home.save_lot.units.find { |existing| key_for(existing.name) == key_for(home.unit_name) }
      unit ||= home.save_lot.units.create!(name: home.unit_name)
      home.record.home_choice = "unit-#{unit.id}"
    elsif home.save_lot
      home.record.home_choice = "lot-#{home.save_lot.id}"
    end

    home.record.save!
  end

  def insert(model, members)
    members.each_slice(1000) do |slice|
      rows = slice.map do |member|
        member.record.attributes.except("id", "created_at", "updated_at").merge("household_id" => member.home&.id)
      end
      ids = model.insert_all!(rows, returning: :id).rows.flatten
      slice.zip(ids) { |member, id| member.id = id }
    end
  end
end
