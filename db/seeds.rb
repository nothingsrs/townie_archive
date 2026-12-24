# Loads the shared game data. Safe to run again after changing the files in db/seeds.

read = ->(file) { YAML.load_file(Rails.root.join("db/seeds/#{file}.yml")) }

ActiveRecord::Base.transaction do
  read.call("lot_types").each do |row|
    LotType.find_or_initialize_by(name: row["name"]).update!(row)
  end
  lot_types = LotType.all.index_by(&:name)

  read.call("worlds").each.with_index do |row, position|
    world = World.find_or_initialize_by(name: row["name"])
    world.update!(row.slice("pack", "pack_type", "destination", "description").merge(position: position))

    row["neighbourhoods"].each.with_index do |name, index|
      world.neighbourhoods.find_or_initialize_by(name: name).update!(position: index)
    end
    neighbourhoods = world.neighbourhoods.reload.index_by(&:name)

    row["lots"].each do |lot|
      world.lots.find_or_initialize_by(name: lot["name"]).update!(
        neighbourhood: lot["neighbourhood"] && neighbourhoods.fetch(lot["neighbourhood"]),
        lot_type: lot["lot_type"] && lot_types.fetch(lot["lot_type"]),
        size: lot["size"],
        building: lot["building"],
        hidden: lot.fetch("hidden", false),
        editable: lot.fetch("editable", true)
      )
    end
  end

  read.call("careers").each.with_index do |row, position|
    Career.find_or_initialize_by(name: row["name"]).update!(row.merge("position" => position))
  end

  # A trait's name can repeat across kinds, so it's found by both. Traits taken off the list go, unless a Sim has them.
  traits = read.call("traits").map do |row|
    Trait.find_or_initialize_by(name: row["name"], kind: row["kind"]).tap { |trait| trait.update!(row.reverse_merge("conflicts" => [])) }
  end
  Trait.where.not(id: traits.map(&:id)).where.missing(:sim_traits).delete_all

  read.call("relationships").each.with_index do |row, position|
    RelationshipType.find_or_initialize_by(name: row["name"]).update!(row.merge("position" => position))
  end

  { "aspirations" => Aspiration, "activities" => Activity, "skills" => Skill, "degrees" => Degree }.each do |file, model|
    read.call(file).each { |row| model.find_or_initialize_by(name: row["name"]).update!(row) }
  end

  # Saves made before a lot existed get their copy here.
  GameSave.find_each(&:add_missing_lots)
end

unless Rails.env.test?
  puts "Loaded #{World.count} worlds, #{Neighbourhood.count} neighbourhoods, " \
       "#{LotType.count} lot types, #{Lot.count} lots, #{Career.count} careers, " \
       "#{Aspiration.count} aspirations, #{Activity.count} club activities, #{Skill.count} skills, " \
       "#{Trait.count} traits and #{RelationshipType.count} relationship labels."
end
