module DynastiesHelper
  ROLE_CHIPS = { "head" => "chip-green", "heir" => "chip-purple", "outcast" => "chip-yellow" }.freeze

  def role_chip(membership)
    tag.span membership.role.humanize, class: [ "chip", ROLE_CHIPS[membership.role] ].compact.join(" ")
  end

  # What's handwritten under a member's photo
  ROLE_NOTES = { "head" => "Dynasty head", "heir" => "Heir", "member" => "Member", "outcast" => "Outcast!" }.freeze

  # "Head: Odessa Hartwell, generation 3"
  def head_note(dynasty)
    "#{dynasty.head ? "Head: #{dynasty.head.name}" : "No head"}, generation #{dynasty.generation}"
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

  # Each ideal keeps the same color everywhere
  def ideal_chip(ideal)
    colors = %w[teal yellow green purple pink]
    tag.span ideal, class: "chip chip-#{colors[Dynasty::IDEALS.index(ideal).to_i % colors.size]}"
  end
end
