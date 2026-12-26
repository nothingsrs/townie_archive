# Says that a Sim, household or lot uses an entry from the library.
class ModAttachment < ApplicationRecord
  # In addresses and forms, a record is written like "sim-12" or "lot-40"
  KINDS = { "sim" => "Sim", "household" => "Household", "lot" => "Lot" }.freeze
  COLUMNS = { "sim" => :sim_id, "household" => :household_id, "lot" => :save_lot_id }.freeze

  belongs_to :mod
  belongs_to :sim, optional: true
  belongs_to :household, optional: true
  belongs_to :save_lot, optional: true

  validates :mod_id, uniqueness: { scope: COLUMNS.values }
  validate :one_record_from_the_same_player

  scope :of, ->(record) { where(COLUMNS[kind_of(record)] => record.id) }
  scope :in_save, ->(game_save) {
    where(sim_id: game_save.sims.select(:id))
      .or(where(household_id: game_save.households.select(:id)))
      .or(where(save_lot_id: game_save.save_lots.select(:id)))
  }

  def self.kind_of(record)
    { Sim => "sim", Household => "household", SaveLot => "lot" }.fetch(record.class)
  end

  def self.key_for(record) = "#{kind_of(record)}-#{record.id}"

  # All the records of one kind in a save. Lots the game doesn't let you edit can't use anything, so they're left out.
  def self.records(game_save, kind)
    lots = game_save.save_lots.where(lot: Lot.where(editable: true))
    { "sim" => game_save.sims, "household" => game_save.households, "lot" => lots }.fetch(kind)
  end

  # Turns "sim-12" back into a record, if it's in the save
  def self.find_record(game_save, key)
    kind, id = key.to_s.split("-")
    raise ActiveRecord::RecordNotFound unless KINDS.key?(kind)

    records(game_save, kind).find(id)
  end

  def record = sim || household || save_lot

  def record=(record)
    public_send("#{COLUMNS[self.class.kind_of(record)]}=", record.id)
  end

  def kind = self.class.kind_of(record)

  private

  def one_record_from_the_same_player
    records = [ sim, household, save_lot ].compact
    return if records.one? && records.first.game_save.user_id == mod&.user_id

    errors.add(:base, "Choose one Sim, household or lot of yours")
  end
end
