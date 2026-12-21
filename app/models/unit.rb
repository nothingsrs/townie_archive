# A home inside a residential rental. It holds one household, or is vacant.
class Unit < ApplicationRecord
  # In the order the Edit pop-up shows them
  RULES = [ "No Social Events", "No Loud Noises", "No Trash Overload", "No Pets", "No Ghosts", "Maximum Occupancy" ].freeze

  MAX_VALUE = 999_999_999
  MAX_RENT = 999_999
  LEASE_DAYS = (1..365)
  RATINGS = (1..5)

  belongs_to :save_lot
  has_one :household

  scope :vacant, -> { where.missing(:household) }

  # Units nobody else lives in, plus the one this household already has.
  scope :open_to, ->(household) {
    others = Household.where.not(id: household.id).where.not(unit_id: nil)
    where(save_lot: household.game_save.save_lots.rentals).where.not(id: others.select(:unit_id))
  }

  normalizes :name, with: ->(name) { name.squish }
  validates :name, presence: true, length: { maximum: 50 },
                   uniqueness: { scope: :save_lot_id, case_sensitive: false }
  normalizes :rules, with: ->(rules) { RULES & rules | rules.compact_blank }

  validates :value, allow_nil: true, numericality: { only_integer: true, in: 0..MAX_VALUE }
  validates :rent_per_day, allow_nil: true, numericality: { only_integer: true, in: 0..MAX_RENT }
  validates :lease_days, allow_nil: true, numericality: { only_integer: true, in: LEASE_DAYS }
  validates :rating, allow_nil: true, numericality: { only_integer: true, in: RATINGS }
  validate :rules_are_in_the_game, if: :rules_changed?
  validate :lot_is_a_rental, on: :create

  after_save :change_resident, if: -> { defined?(@resident_id) }
  before_destroy :move_resident_out

  # The household chosen in the unit form
  attr_writer :resident_id

  def resident_id
    defined?(@resident_id) ? @resident_id : household&.id
  end

  private

  def lot_is_a_rental
    errors.add(:base, "Only residential rentals have units") unless save_lot&.editable? && save_lot.lot_type&.rental?
  end

  def rules_are_in_the_game
    errors.add(:rules, "must come from the list") if (rules - RULES).any?
  end

  def change_resident
    return if @resident_id.to_s == household&.id.to_s

    move_resident_out
    save_lot.game_save.households.find(@resident_id).update!(home_choice: "unit-#{id}") if @resident_id.present?
    reset_household
  end

  def move_resident_out
    household&.update!(home_choice: "")
  end
end
