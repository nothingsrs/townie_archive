# A business run by one Sim, either from their own home or on a small business venue.
class SmallBusiness < ApplicationRecord
  belongs_to :game_save
  belongs_to :owner, class_name: "Sim"
  belongs_to :save_lot, optional: true # only for a separate lot

  enum :location, { home: "home", separate: "separate" }, prefix: true, validate: true

  scope :by_name, -> { order(arel_table[:name].lower, :id) }

  normalizes :name, :kind, with: ->(text) { text.squish.presence }

  # A home business follows its owner when they move, so it doesn't store a lot
  before_validation { self.save_lot = nil if location_home? }

  validates :name, presence: true
  validates :name, :kind, length: { maximum: 100 }
  validate :owner_is_in_the_same_save, if: -> { owner && owner_id_changed? }
  validate :lot_is_a_free_venue, if: -> { save_lot_id && save_lot_id_changed? }

  after_save { @relabelled_home = (SaveLot.mark_home_business(owner.household&.save_lot_id) if location_home?) }

  # The home lot whose type changed in the last save, if any
  attr_reader :relabelled_home

  # Where the business is, or nil if it doesn't have a lot yet
  def lot
    location_home? ? owner.household&.save_lot : save_lot
  end

  def home_not_allowed?
    location_home? && lot&.lot_type.present? && !lot.lot_type.allows_home_business?
  end

  private

  def owner_is_in_the_same_save
    errors.add(:base, "That Sim isn't in this save") unless owner.game_save_id == game_save_id
  end

  def lot_is_a_free_venue
    return if game_save&.save_lots&.free_venues_for(self)&.exists?(save_lot_id)

    errors.add(:base, "That lot isn't available. Choose another small business venue.")
  end
end
