module ClubsHelper
  JOINING_LABELS = { "open" => "Open to join", "invite" => "Invite only" }.freeze
  WEALTH_NOTES = {
    "Poor" => "under §10,000", "Middle class" => "§10,000 to §500,000", "Wealthy" => "over §500,000"
  }.freeze

  def joining_chip(club)
    tag.span JOINING_LABELS.fetch(club.joining), class: "chip #{club.joining_open? ? "chip-green" : "chip-pink"}"
  end

  # For the Add members pop-up: "Elder, she / her", plus a warning if they don't meet the club's requirements
  def member_note(club, sim)
    safe_join([ sim_note(sim), unmet_note(club, sim) ].compact, ". ")
  end

  # "Doesn't meet: age", or nothing if they meet all of the club's requirements
  def unmet_note(club, sim)
    unmet = club.unmet_kinds(sim).map { |kind| ClubRequirement::KINDS[kind].downcase }
    tag.span("Doesn't meet: #{unmet.to_sentence}", class: "unmet") if unmet.any?
  end

  # "Gardening level 2 or higher", "Poor (under §10,000)"
  def requirement_text(requirement)
    case requirement.kind
    when "skill" then "#{requirement.value} level #{requirement.level} or higher"
    when "wealth" then "#{requirement.value} (#{WEALTH_NOTES[requirement.value]})"
    else requirement.value
    end
  end

  # The values of one type that the club doesn't have yet, as rows to tick
  def requirement_rows(club, kind)
    taken = club.requirements.select { |requirement| requirement.kind == kind }.map(&:value)

    (ClubRequirement.values_for(kind) - taken).map do |value|
      [ "#{kind}:#{value}", kind == "wealth" ? "#{value} (#{WEALTH_NOTES[value]})" : value ]
    end
  end

  # "Any café", with the menu's first group for lot types and one for each world after it
  def hangout_choices(club)
    homes = club.member_homes
    types = LotType.where(residential: false).order(:name).map { |type| [ any_lot(type), "type-#{type.id}" ] }
    lots = club.game_save.save_lots.includes(:lot_type, lot: :world)
               .select { |save_lot| save_lot.lot_type&.residential? == false || homes.key?(save_lot.id) }
               .sort_by(&:name).group_by { |save_lot| save_lot.world.name }
    worlds = lots.sort.map do |world, save_lots|
      [ world, save_lots.map { |save_lot| [ hangout_label(save_lot, homes[save_lot.id]), "lot-#{save_lot.id}" ] } ]
    end

    [ [ "Any lot of one type", types ], *worlds ]
  end

  # "Magnolia Blossom · Park", or "Crick Cabana · Odessa Hartwell's home"
  def hangout_label(save_lot, residents)
    note = residents ? "#{residents.map(&:name).to_sentence}'s home" : save_lot.lot_type.name
    "#{save_lot.name} · #{note}"
  end

  def any_lot(lot_type)
    "Any #{lot_type.name.downcase}"
  end

  # Members come first, since one of them is the likeliest leader
  def leader_options(club)
    member_ids = club.club_memberships.map(&:sim_id)
    members, others = club.game_save.sims.by_name.partition { |sim| member_ids.include?(sim.id) }
    groups = { "Members" => members, "Other Sims" => others }.reject { |_, sims| sims.empty? }

    grouped_options_for_select(groups.transform_values { |sims| sims.map { |sim| [ sim.name, sim.id ] } }, club.leader_id)
  end
end
