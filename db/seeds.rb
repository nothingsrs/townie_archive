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

  # Saves made before a lot existed get their copy here.
  GameSave.find_each(&:add_missing_lots)
end

unless Rails.env.test?
  puts "Loaded #{World.count} worlds, #{Neighbourhood.count} neighbourhoods, " \
       "#{LotType.count} lot types and #{Lot.count} lots."
end
