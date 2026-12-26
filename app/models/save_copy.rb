# Duplicates a save, or some parts of it. Not a database table.
#
# Each record gets a new ID in the copy, so every step returns a list of { old ID => new ID }.
# Later steps use those lists to connect the copies to each other instead of to the originals.
# A part that's left out has an empty list, so connections to it end up blank.
class SaveCopy
  PARTS = %w[sims households lots clubs dynasties mods].freeze

  attr_reader :original, :game_save, :parts

  def initialize(original, name: nil, parts: PARTS)
    @original = original
    @parts = PARTS & parts
    @game_save = GameSave.new(
      user: original.user, name: name || "Copy of #{original.name}".truncate(100),
      starting_season: original.starting_season, notes: original.notes
    )
  end

  def part?(name) = parts.include?(name)

  # True if it worked. If any step fails, nothing is kept.
  def save
    GameSave.transaction do
      next false unless game_save.save

      @lots = part?("lots") ? copy_lots : {}
      @units = part?("lots") ? copy_units : {}
      @households = part?("households") ? copy_households : {}
      @sims = part?("sims") ? copy_sims : {}
      copy_owners
      copy_clubs if part?("clubs")
      copy_dynasties if part?("dynasties")
      copy_mods if part?("mods")
      copy_photos
      true
    end
  end

  private

  # A new save already has every lot with its original details, so this copies the player's changes over them.
  def copy_lots
    sql = SaveLot.sanitize_sql([ <<~SQL, { copy: game_save.id, original: original.id } ])
      UPDATE save_lots SET name = source.name, lot_type_id = source.lot_type_id, build_status = source.build_status,
                           value = source.value, notes = source.notes
      FROM save_lots AS source
      WHERE save_lots.game_save_id = :copy AND source.game_save_id = :original AND save_lots.lot_id = source.lot_id
    SQL
    SaveLot.with_connection { |connection| connection.execute(sql) }

    copies = SaveLot.where(game_save_id: game_save.id).pluck(:lot_id, :id).to_h
    SaveLot.where(game_save_id: original.id).pluck(:id, :lot_id).to_h { |id, lot_id| [ id, copies[lot_id] ] }
  end

  def copy_units
    copy(Unit.where(save_lot_id: @lots.keys)) { |unit| { save_lot_id: @lots[unit.save_lot_id] } }
  end

  def copy_households
    households = copy(Household.where(game_save_id: original.id)) do |household|
      { game_save_id: game_save.id, save_lot_id: @lots[household.save_lot_id], unit_id: @units[household.unit_id] }
    end

    @pets = copy(Pet.where(household_id: households.keys)) { |pet| { household_id: households[pet.household_id] } }
    households
  end

  def copy_sims
    sims = copy(Sim.where(game_save_id: original.id)) do |sim|
      { game_save_id: game_save.id, household_id: @households[sim.household_id] }
    end

    copy(SimTrait.where(sim_id: sims.keys)) { |sim_trait| { sim_id: sims[sim_trait.sim_id] } }
    copy(SimSkill.where(sim_id: sims.keys)) { |sim_skill| { sim_id: sims[sim_skill.sim_id] } }
    copy(Relationship.where(sim_id: sims.keys)) { |row| { sim_id: sims[row.sim_id], other_sim_id: sims[row.other_sim_id] } }

    copy(SmallBusiness.where(game_save_id: original.id)) do |business|
      { game_save_id: game_save.id, owner_id: sims[business.owner_id], save_lot_id: @lots[business.save_lot_id] }
    end
    sims
  end

  # Households that own rentals and businesses. These come last because lots are copied before households.
  def copy_owners
    SaveLot.where(id: @lots.keys).where.not(owner_id: nil).pluck(:id, :owner_id).each do |lot_id, owner_id|
      SaveLot.where(id: @lots[lot_id]).update_all(owner_id: @households[owner_id])
    end

    game_save.update_columns(default_rental_owner_id: @households[original.default_rental_owner_id])
  end

  def copy_clubs
    @clubs = clubs = copy(Club.where(game_save_id: original.id)) do |club|
      { game_save_id: game_save.id, leader_id: @sims[club.leader_id], hangout_lot_id: @lots[club.hangout_lot_id] }
    end

    [ ClubRequirement, ClubActivity ].each do |detail|
      copy(detail.where(club_id: clubs.keys)) { |record| { club_id: clubs[record.club_id] } }
    end

    copy(ClubMembership.where(club_id: clubs.keys, sim_id: @sims.keys)) do |membership|
      { club_id: clubs[membership.club_id], sim_id: @sims[membership.sim_id] }
    end
  end

  def copy_dynasties
    @dynasties = dynasties = copy(Dynasty.where(game_save_id: original.id)) { { game_save_id: game_save.id } }

    copy(DynastyMembership.where(dynasty_id: dynasties.keys, sim_id: @sims.keys)) do |membership|
      { dynasty_id: dynasties[membership.dynasty_id], sim_id: @sims[membership.sim_id] }
    end

    copy(DynastyRelationship.where(dynasty_id: dynasties.keys)) do |pair|
      first, second = [ dynasties[pair.dynasty_id], dynasties[pair.other_id] ].sort
      { dynasty_id: first, other_id: second }
    end
  end

  # The library belongs to the player, so only what's required and attached is copied
  def copy_mods
    copy(ModRequirement.where(game_save_id: original.id)) { { game_save_id: game_save.id } }

    attached = ModAttachment.where(sim_id: @sims.keys).or(ModAttachment.where(household_id: @households.keys))
                            .or(ModAttachment.where(save_lot_id: @lots.keys))
    copy(attached) do |attachment|
      { sim_id: @sims[attachment.sim_id], household_id: @households[attachment.household_id],
        save_lot_id: @lots[attachment.save_lot_id] }
    end
  end

  # Writes rows straight to the database. The originals were already checked when they were saved, and
  # this skips the steps that normally follow a save, such as a home changing its lot type.
  # Both saves share the picture's file. It's only deleted once neither of them uses it.
  def copy_photos
    copies = { "Sim" => @sims, "Household" => @households, "SaveLot" => @lots,
               "Pet" => @pets, "Club" => @clubs, "Dynasty" => @dynasties }

    original.photos.includes(image_attachment: :blob, small_attachment: :blob).find_each do |photo|
      record_id = copies[photo.record_type]&.dig(photo.record_id)
      next unless record_id

      game_save.photos.create!(record_type: photo.record_type, record_id: record_id, caption: photo.caption, focus_x: photo.focus_x, focus_y: photo.focus_y,
                               image: photo.image.blob, small: photo.small.blob)
    end
  end

  def copy(records)
    records.order(:id).each_with_object({}) do |record, ids|
      row = record.attributes.except("id", "updated_at").merge(yield(record).stringify_keys)
      ids[record.id] = record.class.insert!(row).rows.first.first
    end
  end
end
