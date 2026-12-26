# Everything in a save, as a spreadsheet with a tab for each kind of thing. Not a database table.
# Households, Sims and Pets start with the same columns as the import template.
class SaveExport
  def initialize(game_save)
    @game_save = game_save
  end

  # "Oakmere Legacy" becomes "townie-archive-oakmere-legacy.xlsx"
  def filename
    "townie-archive-#{@game_save.name.parameterize.presence || "save"}.xlsx"
  end

  def to_xlsx
    XlsxFile.new(tabs).to_s
  end

  # { tab name => rows }, with the headings as the first row
  def tabs
    {
      "About this save" => about, "Households" => household_rows, "Sims" => sim_rows, "Relationships" => relationship_rows, "Pets" => pet_rows,
      "Lots" => lot_rows, "Units" => unit_rows, "Small businesses" => business_rows,
      "Clubs" => club_rows, "Club members" => club_member_rows,
      "Dynasties" => dynasty_rows, "Dynasty members" => dynasty_member_rows,
      "Dynasty relationships" => dynasty_relationship_rows, "Mods & CC" => mod_rows
    }
  end

  private

  # Loaded once each, because several tabs use them
  def households = @households ||= @game_save.households.by_name.includes(:pets, :unit).to_a
  def sims = @sims ||= @game_save.sims.by_name.includes(:career, :school_activity, :degree, :aspiration, :traits, :sim_skills).to_a
  def clubs = @clubs ||= @game_save.clubs.sorted("name").includes(:requirements, :activities, :club_memberships, :hangout_lot_type).to_a
  def dynasties = @dynasties ||= @game_save.dynasties.sorted("name").includes(:dynasty_memberships).to_a

  def lots
    @lots ||= @game_save.save_lots.includes(:lot_type, :units, lot: %i[world neighbourhood])
                        .sort_by { |save_lot| [ save_lot.world.position, save_lot.lot.name ] }
  end

  def household_names = @household_names ||= names(households)
  def sim_names = @sim_names ||= names(sims)
  def club_names = @club_names ||= names(clubs)
  def dynasty_names = @dynasty_names ||= names(dynasties)
  def lots_by_id = @lots_by_id ||= lots.index_by(&:id)

  # { id => name }. If two share a name, they become "Bella Goth #12" and "Bella Goth #40",
  # so it's always clear which one another tab means. The number is in their ID column.
  def names(records)
    uses = records.map { |record| record.name.downcase }.tally
    records.to_h { |record| [ record.id, uses[record.name.downcase] > 1 ? "#{record.name} ##{record.id}" : record.name ] }
  end

  # A lot's world, and its name in the game. Together they never repeat, even if the player renames it.
  def place(save_lot_id)
    save_lot = lots_by_id[save_lot_id]
    save_lot ? [ save_lot.world.name, save_lot.lot.name ] : [ nil, nil ]
  end

  def yes_no(value) = value ? "Yes" : "No"
  def list(items) = items.join("; ").presence

  def about
    [
      [ "Save", @game_save.name ],
      [ "Starting season", @game_save.starting_season&.humanize ],
      [ "Default rental owner", household_names[@game_save.default_rental_owner_id] ],
      [ "Notes", @game_save.notes ],
      [ "Exported", Time.current.utc.strftime("%-d %B %Y, %H:%M UTC") ],
      [ "Lot names", "Every tab uses the lot's name in the game. If you renamed it, your name is on the Lots tab." ],
      [ "Names with a number", "Two things share that name. The number matches the ID column on their own tab." ],
      [ "Relationships", "Each row reads: Sim is Other Sim's relationship. Cosima · Child · Odessa means Cosima is Odessa's child." ],
      [ "Mods & CC", "Your whole library, with what this save needs and where it's used." ]
    ]
  end

  def household_rows
    rows = households.map do |household|
      [ household.name, *place(household.save_lot_id), household.unit&.name, household.funds, household.generation,
        yes_no(household.roommates?), yes_no(household.ea_family?), household.notes, household.look_summary, household.id ]
    end

    [ [ "Household name", "World", "Lot", "Unit", "Funds", "Generation", "Roommates", "EA family", "Notes", "Page look", "ID" ], *rows ]
  end

  def sim_rows
    rows = sims.map do |sim|
      [ sim.first_name, sim.last_name, sim.pronouns, sim.age.humanize, sim.life_state,
        sim.career&.name || "No career", sim.aspiration&.name, household_names[sim.household_id], sim.notes,
        sim.occupation, sim.school_activity&.name, sim.university_status.humanize, sim.university_name,
        sim.degree&.name, yes_no(sim.distinguished?), yes_no(sim.honors?),
        list(sim.traits.map(&:name)), list(sim.sim_skills.map { |row| "#{row.skill.name} #{row.level}" }), sim.look_summary, sim.id ]
    end

    [ [ "First name", "Last name", "Pronouns", "Age", "Life state", "Career", "Aspiration",
        "Household", "Notes", "Occupation", "School activity", "University", "School", "Degree", "Distinguished", "Honors",
        "Traits", "Skills", "Page look", "ID" ], *rows ]
  end

  # Each pair once, reading "Sim is Other Sim's Relationship": Cosima Hartwell · Child · Odessa Hartwell
  def relationship_rows
    rows = Relationship.where(sim_id: sims.map(&:id)).includes(:relationship_type).map do |row|
      [ sim_names[row.other_sim_id], row.relationship_type.name, sim_names[row.sim_id] ]
    end

    [ [ "Sim", "Relationship", "Other Sim" ], *rows.sort ]
  end

  def pet_rows
    rows = households.flat_map do |household|
      household.pets.map { |pet| [ pet.name, pet.species.humanize, household_names[household.id], pet.breed ] }
    end

    [ [ "Pet name", "Species", "Household", "Breed" ], *rows ]
  end

  def lot_rows
    rows = lots.map do |save_lot|
      [ *place(save_lot.id), (save_lot.name if save_lot.name != save_lot.lot.name), save_lot.neighbourhood&.name,
        save_lot.lot_type&.name, save_lot.size, save_lot.build_status.humanize, save_lot.value,
        household_names[save_lot.owner_id], save_lot.notes ]
    end

    [ [ "World", "Lot", "Your name for it", "Neighborhood", "Lot type", "Size", "Build status", "Value", "Owner", "Notes" ], *rows ]
  end

  def unit_rows
    residents = households.select(&:unit_id).to_h { |household| [ household.unit_id, household_names[household.id] ] }
    rows = lots.flat_map { |save_lot| save_lot.units.map { |unit| [ *place(save_lot.id), unit.name, residents[unit.id], *unit_details(unit) ] } }

    [ [ "World", "Lot", "Unit", "Household", "Value", "Rent per day", "Lease length (days)", "Rating", "Rules" ], *rows ]
  end

  def unit_details(unit)
    [ unit.value, unit.rent_per_day, unit.lease_days, unit.rating, list(unit.rules) ]
  end

  def business_rows
    rows = @game_save.small_businesses.by_name.map do |business|
      [ business.name, business.kind, sim_names[business.owner_id],
        business.location_home? ? "Home" : "Separate lot", *place(business.save_lot_id) ]
    end

    [ [ "Business name", "Type", "Owner", "Runs from", "World", "Lot" ], *rows ]
  end

  def club_rows
    rows = clubs.map do |club|
      requirements = club.requirements.map do |requirement|
        "#{ClubRequirement::KINDS[requirement.kind]}: #{requirement.value}#{" level #{requirement.level}" if requirement.level}"
      end

      [ club.name, club.description, sim_names[club.leader_id], ClubsHelper::JOINING_LABELS[club.joining],
        list(requirements), list(club.activities.map(&:name).sort), *place(club.hangout_lot_id), club.hangout_lot_type&.name, club.id ]
    end

    [ [ "Club name", "Description", "Leader", "Joining", "Requirements", "Activities",
        "Hangout world", "Hangout lot", "Hangout lot type", "ID" ], *rows ]
  end

  def club_member_rows
    rows = clubs.flat_map do |club|
      club.club_memberships.map { |membership| [ club_names[club.id], sim_names[membership.sim_id] ] }.sort
    end

    [ [ "Club", "Sim" ], *rows ]
  end

  def dynasty_rows
    rows = dynasties.map do |dynasty|
      [ dynasty.name, dynasty.generation, dynasty.prestige, dynasty.unity, list(dynasty.ideals), list(dynasty.skills), dynasty.id ]
    end

    [ [ "Dynasty name", "Generation", "Prestige", "Unity", "Ideals", "Skills", "ID" ], *rows ]
  end

  def dynasty_member_rows
    order = DynastyMembership.roles.keys
    rows = dynasties.flat_map do |dynasty|
      dynasty.dynasty_memberships.sort_by { |membership| [ order.index(membership.role), sim_names[membership.sim_id] ] }
             .map { |membership| [ dynasty_names[dynasty.id], sim_names[membership.sim_id], membership.role.humanize ] }
    end

    [ [ "Dynasty", "Sim", "Role" ], *rows ]
  end

  def dynasty_relationship_rows
    rows = DynastyRelationship.where(dynasty_id: dynasty_names.keys).order(:id).map do |pair|
      [ dynasty_names[pair.dynasty_id], pair.kind.humanize, dynasty_names[pair.other_id] ]
    end

    [ [ "Dynasty", "Relationship", "Other dynasty" ], *rows ]
  end

  def mod_rows
    required = ModRequirement.where(game_save: @game_save).pluck(:mod_id).to_set
    attachments = ModAttachment.in_save(@game_save).order(:id).group_by(&:mod_id)
    rows = @game_save.user.mods.by_name.map do |mod|
      [ mod.name, Mod::KINDS[mod.kind], mod.category, mod.url, mod.source, yes_no(mod.installed?),
        yes_no(required.include?(mod.id)), list(attachments.fetch(mod.id, []).map { |attachment| used_by(attachment) }), mod.notes, mod.creator ]
    end

    [ [ "Name", "Type", "Category", "Link", "Source", "Installed", "Required in this save", "Used by", "Notes", "Creator" ], *rows ]
  end

  # "Sim: Odessa Hartwell" or "Lot: Crick Cabana, Willow Creek"
  def used_by(attachment)
    if attachment.sim_id then "Sim: #{sim_names[attachment.sim_id]}"
    elsif attachment.household_id then "Household: #{household_names[attachment.household_id]}"
    else "Lot: #{place(attachment.save_lot_id).reverse.join(", ")}"
    end
  end
end
