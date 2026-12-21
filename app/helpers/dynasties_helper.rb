module DynastiesHelper
  ROLE_CHIPS = { "head" => "chip-green", "heir" => "chip-purple", "outcast" => "chip-yellow" }.freeze

  def role_chip(membership)
    tag.span membership.role.humanize, class: [ "chip", ROLE_CHIPS[membership.role] ].compact.join(" ")
  end

  # "Head: Odessa Hartwell · Generation 3"
  def head_note(dynasty)
    "#{dynasty.head ? "Head: #{dynasty.head.name}" : "No head"} · Generation #{dynasty.generation}"
  end

  # Names the two dynasties when there's only one pair
  def relationships_note(pairs)
    case pairs.size
    when 0 then "None yet"
    when 1 then "#{pairs.first.dynasty.name} and #{pairs.first.other.name}"
    else "Between #{pluralize(pairs.flat_map { |pair| [ pair.dynasty_id, pair.other_id ] }.uniq.size, "dynasty")}"
    end
  end

  # "Generation 3 · 8 members"
  def dynasty_summary(dynasty)
    "Generation #{dynasty.generation} · #{pluralize(dynasty.dynasty_memberships.size, "member")}"
  end

  # "Hartwell Legacy · Heir"
  def sim_dynasty_label(sim)
    membership = sim.dynasty_membership
    return "No dynasty" unless membership

    membership.role_member? ? membership.dynasty.name : "#{membership.dynasty.name} · #{membership.role.humanize}"
  end

  # "Garden Society +1"
  def sim_clubs_label(sim)
    first, *others = sim.clubs.map(&:name).sort_by(&:downcase)
    return "No clubs" unless first

    others.any? ? "#{first} +#{others.size}" : first
  end
end
