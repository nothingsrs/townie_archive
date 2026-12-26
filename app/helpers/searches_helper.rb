module SearchesHelper
  HEADINGS = { mods: "Mods & CC", small_businesses: "Small businesses" }.freeze

  def search_heading(kind)
    HEADINGS.fetch(kind, kind.to_s.humanize)
  end

  # Small businesses don't have a page of their own, so they open their owner's
  def search_destination(record)
    record.is_a?(SmallBusiness) ? record.owner : record
  end

  # The short line under each name
  def search_note(record)
    case record
    when Sim then [ record.age.humanize, record.household&.name ].compact.join(", ")
    when Household then "#{record_note(record)}, #{member_summary(record)}"
    when SaveLot then [ record.world.name, record.lot_type&.name ].compact.join(", ")
    when Club then pluralize(record.club_memberships.size, "member")
    when Dynasty then dynasty_summary(record)
    when SmallBusiness then [ record.kind, "owned by #{record.owner.name}" ].compact.join(", ").upcase_first
    when Mod then [ kind_name(record), record.category, record.source ].compact.join(", ")
    when World then record.pack
    end
  end

  # The full list with the same search, for kinds that have one
  def search_more_path(kind, words)
    case kind
    when :sims then sims_path(q: words)
    when :households then households_path(q: words)
    when :clubs then clubs_path(q: words)
    when :dynasties then dynasties_path(q: words)
    when :mods then mods_path(q: words)
    end
  end
end
