# One save's copy of a lot, which the player can change.
class SaveLot < ApplicationRecord
  include HasPhoto

  MAX_VALUE = 999_999_999

  belongs_to :game_save
  belongs_to :lot
  belongs_to :lot_type, optional: true
  belongs_to :owner, class_name: "Household", optional: true # only for rentals and businesses
  has_many :units, -> { order(:created_at, :id) }
  has_many :households                              # everyone here, including in units
  has_one :household, -> { where(unit_id: nil) }    # the one household on an ordinary lot
  has_one :small_business                           # the one at this venue

  scope :rentals, -> { where(lot_type: LotType.where(name: LotType::RENTAL)) }
  scope :venues, -> { where(lot_type: LotType.where(name: LotType::VENUE)) }
  scope :ownable, -> { where(lot_type: LotType.where(name: [ LotType::RENTAL, *LotType::BUSINESSES ])) }

  # Venues without a business, plus the one this business already has.
  scope :free_venues_for, ->(business) {
    others = SmallBusiness.where.not(id: business.id).where.not(save_lot_id: nil)
    venues.where.not(id: others.select(:save_lot_id))
  }

  # Homes nobody else lives on, plus the one this household already has.
  scope :open_to, ->(household) {
    others = Household.on_a_lot.where.not(id: household.id)
    where(lot_type: LotType.homes).where.not(id: others.select(:save_lot_id))
  }

  enum :build_status,
       { not_started: "not_started", in_progress: "in_progress", completed: "completed" },
       validate: true

  delegate :world, :neighbourhood, :size, :hidden?, :editable?, :fixed_type?, to: :lot

  normalizes :name, with: ->(name) { name.squish }
  validates :name, presence: true, length: { maximum: 100 }
  validates :lot_type, presence: true, if: :lot_type_id
  validates :value, allow_nil: true,
                    numericality: { only_integer: true, in: 0..MAX_VALUE }
  validate :lot_can_be_edited, on: :update
  validate :apartments_are_fixed, on: :update, if: :lot_type_id_changed?
  validate :everyone_keeps_a_home, on: :update, if: :lot_type_id_changed?
  validate :owner_is_in_the_same_save, if: -> { owner_id && owner_id_changed? }

  # An owner belongs to one kind of lot, so changing the type clears it, along with any units.
  before_save -> { self.owner = nil }, if: :owner_no_longer_applies?
  after_save -> { units.destroy_all }, if: -> { saved_change_to_lot_type_id? && !lot_type&.rental? }

  # A business that loses its venue stays in the save, without a lot.
  after_save -> { SmallBusiness.where(save_lot_id: id).update_all(save_lot_id: nil) },
             if: -> { saved_change_to_lot_type_id? && !lot_type&.venue? }

  # Businesses run from home by the Sims who live here
  def home_businesses
    SmallBusiness.location_home.where(owner: Sim.where(household: households)).by_name
  end

  # The game relabels a Residential lot once a business is run from it, so this does too.
  # Other homes, such as apartments, keep their type. Returns the lot if it changed.
  def self.mark_home_business(id)
    save_lot = joins(:lot_type).find_by(id: id, lot_types: { name: "Residential" })
    return unless save_lot&.editable? && save_lot.home_businesses.exists?

    new_type = LotType.find_by(name: LotType::HOME_BUSINESS)
    save_lot if new_type && save_lot.update(lot_type: new_type)
  end

  # Rentals without their own owner use the save's default one, if there is one. Businesses don't.
  def current_owner
    return unless lot_type&.ownable?

    owner || (game_save.default_rental_owner if lot_type.rental?)
  end

  # Fills in the original details. Nothing changes until the lot is saved.
  def assign_defaults
    assign_attributes(name: lot.name, lot_type: lot.lot_type, build_status: "not_started",
                      value: nil, notes: nil, owner: nil)
  end

  # Who can't stay if the lot is saved with its new type.
  def households_to_move_out
    households.reject { |household| household.unit_id ? lot_type&.rental? : lot_type&.home? }
  end

  # Gives each household its new home, then saves the lot. If any part fails, nothing changes.
  # new_homes looks like { "3" => "lot-12", "4" => "" }, where "" means no home.
  def save_and_move_out(moving, new_homes)
    transaction do
      moving.each do |household|
        household.home_choice = new_homes[household.id.to_s]
        household.save || raise(ActiveRecord::Rollback)
      end

      households.reset
      save || raise(ActiveRecord::Rollback)
    end
  end

  # Makes addresses readable: /lots/12-crick-cabana
  def to_param
    "#{id}-#{name.parameterize}"
  end

  private

  # A new type can still come with a new owner, as long as they're saved together.
  def owner_no_longer_applies?
    !lot_type&.ownable? || (lot_type_id_changed? && !owner_id_changed?)
  end

  def lot_can_be_edited
    errors.add(:base, "#{lot.name} can't be edited") unless editable?
  end

  # Going back to the game's own type is fine, for apartments that were changed before this rule
  def apartments_are_fixed
    return if lot_type_id == lot.lot_type_id

    errors.add(:base, "The game doesn't let apartments change lot type") if fixed_type?
    errors.add(:base, "The game doesn't let other lots become apartments") if lot_type&.apartment?
  end

  def everyone_keeps_a_home
    return if households_to_move_out.empty?

    errors.add(:base, :occupied, message: "Move everyone out before choosing this lot type.")
  end

  def owner_is_in_the_same_save
    errors.add(:base, "That owner isn't in this save") unless owner&.game_save_id == game_save_id
  end
end
