module ModsHelper
  STATUSES = { "Installed" => "installed", "Not installed" => "missing" }.freeze

  KIND_CHIPS = { "mod" => "chip-teal", "cc" => "chip-purple", "file" => "chip-pink" }.freeze

  def kind_name(mod) = Mod::KINDS[mod.kind]

  def kind_chip(mod) = tag.span(kind_name(mod), class: "chip #{KIND_CHIPS[mod.kind]}")

  # "patreon.com/cottageclutter"
  def short_link(mod, length: 60)
    truncate(mod.url.sub(%r{\Ahttps?://(www\.)?}i, "").chomp("/"), length: length)
  end

  # Something required but not installed stands out in pink
  def installed_chip(mod, required)
    return tag.span("Installed", class: "chip chip-green") if mod.installed?

    tag.span "Not installed", class: "chip #{"chip-pink" if required}".strip
  end

  def required_chip(required)
    required ? tag.span("Required", class: "chip chip-yellow") : tag.span("Optional", class: "chip")
  end

  # What uses an entry in the open save, such as [ "Crick Cabana +1", "Lot", the first lot ]
  def used_by(mod, game_save)
    return [ "General", "Whole game" ] if mod.mod_attachments.empty?

    here = mod.mod_attachments.select { |attachment| attachment.record.game_save_id == game_save.id }
    return [ "Not in this save", "Used in another" ] if here.empty?

    first, *others = here.sort_by { |attachment| attachment.record.name.downcase }
    [ others.any? ? "#{first.record.name} +#{others.size}" : first.record.name,
      here.map { |attachment| ModAttachment::KINDS[attachment.kind] }.uniq.to_sentence.capitalize, first.record ]
  end

  # "Elder · Willow Fen" for a Sim, or the world for a household or lot
  def record_note(record)
    case record
    when Sim then [ record.age.humanize, record.household&.name ].compact.join(" · ")
    when Household then record.save_lot&.world&.name || "No world"
    else record.world.name
    end
  end

  def used_by_options(selected)
    kinds = ModAttachment::KINDS.map { |kind, name| [ name.pluralize, kind ] }
    options_for_select([ [ "General (whole game)", "general" ], *kinds ], selected)
  end

  # Every Sim, household and lot in a save that can use mods, grouped for a menu
  def record_options(game_save, selected)
    groups = {
      "Sims" => game_save.sims.by_name,
      "Households" => game_save.households.by_name,
      "Lots" => ModAttachment.records(game_save, "lot").order(:name, :id).includes(lot: :world)
    }

    grouped_options_for_select(
      groups.transform_values do |records|
        records.map { |record| [ record.is_a?(SaveLot) ? "#{record.name} (#{record.world.name})" : record.name, ModAttachment.key_for(record) ] }
      end, selected
    )
  end

  # The player's own sources, for the filter
  def source_options(mods, selected)
    sources = mods.where.not(source: nil).distinct.pluck(:source).sort_by(&:downcase)
    options_for_select([ *sources, [ "No link", "none" ] ], selected)
  end
end
