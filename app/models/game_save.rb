class GameSave < ApplicationRecord
  DEFAULT_NAME = "Default save"
  has_many :save_lots, dependent: :delete_all
  after_create :add_missing_lots

  belongs_to :user

  enum :starting_season,
       { spring: "spring", summer: "summer", fall: "fall", winter: "winter" },
       validate: {allow_nil: true}

  normalizes :name, with: ->(name) { name.squish }
  validates :name, presence: true, length: { maximum: 100 }

  def lots_in(world)
    save_lots.includes(:lot_type, lot: :neighbourhood)
             .where(lots: { world_id: world.id })
             .order(:name)
  end

  # Copies in any lots this save doesn't have yet.
  def add_missing_lots
    rows = Lot.where.not(id: save_lots.select(:lot_id))
              .pluck(:id, :name, :lot_type_id)
              .map do |lot_id, name, lot_type_id|
      { game_save_id: id, lot_id: lot_id, name: name, lot_type_id: lot_type_id }
    end

    SaveLot.insert_all(rows) if rows.any?
  end
end
