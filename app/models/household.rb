class Household < ApplicationRecord
  include PageLook
  include HasPhoto

  MAX_FUNDS = 999_999_999
  MAX_GENERATION = 999
  GAME_LIMIT = 8 # Mods can raise this, so going over only shows a warning

  TYPES = {
    "single" => "Single Sim", "small" => "Small family",
    "large" => "Large family", "roommates" => "Roommates"
  }.freeze

  SIM_COUNT = "(SELECT COUNT(*) FROM sims WHERE sims.household_id = households.id)".freeze
  MEMBER_COUNT = "(#{SIM_COUNT} + (SELECT COUNT(*) FROM pets WHERE pets.household_id = households.id " \
                 "AND pets.species <> 'small_pet'))".freeze

  belongs_to :game_save
  belongs_to :save_lot, optional: true # none means no home, such as a townie
  belongs_to :unit, optional: true     # only when the lot is a rental
  has_many :pets, -> { order(:created_at) }, dependent: :destroy
  has_many :sims, -> { order(:created_at, :id) }, dependent: :nullify

  scope :by_name, -> { order(arel_table[:name].lower, :id) }
  scope :on_a_lot, -> { where.not(save_lot_id: nil) }

  # The same rules as household_type below, for filtering
  scope :of_type, ->(type) {
    families = where(roommates: false).where("#{SIM_COUNT} > 0")

    case type
    when "single" then families.where("#{MEMBER_COUNT} = 1")
    when "small" then families.where("#{MEMBER_COUNT} BETWEEN 2 AND 4")
    when "large" then families.where("#{MEMBER_COUNT} >= 5")
    when "roommates" then where(roommates: true)
    else none
    end
  }

  normalizes :name, with: ->(name) { name.squish }

  before_validation { self.save_lot = unit.save_lot if unit }

  validates :name, presence: true, length: { maximum: 100 }
  validates :funds, allow_nil: true,
                    numericality: { only_integer: true, in: 0..MAX_FUNDS }
  validates :generation, numericality: { only_integer: true, in: 1..MAX_GENERATION }
  validate :home_is_free, if: -> { save_lot_id_changed? || unit_id_changed? }

  # Home businesses move in with their owners
  after_save -> { SaveLot.mark_home_business(save_lot_id) }, if: :saved_change_to_save_lot_id?

  # Narrows the household list. Blank filters are ignored.
  def self.matching(filters)
    households = all
    households = households.where("households.name ILIKE ?", "%#{sanitize_sql_like(filters[:q].strip)}%") if filters[:q].present?
    households = households.joins(save_lot: :lot).where(lots: { world_id: filters[:world] }) if filters[:world].present?
    households = households.of_type(filters[:type]) if filters[:type].present?
    households = households.where(generation: filters[:generation]) if filters[:generation].present?
    households = households.where(ea_family: filters[:ea_family] == "yes") if filters[:ea_family].present?

    case filters[:home]
    when "yes" then households.on_a_lot
    when "no" then households.where(save_lot_id: nil)
    else households
    end
  end

  # Sims and pets. Small pets don't count.
  def member_count
    sims.size + pets.reject(&:small_pet?).size
  end

  # Worked out from its members, except Roommates. Nil until it has a Sim.
  def household_type
    return "roommates" if roommates?
    return if sims.empty?

    case member_count
    when 1 then "single"
    when 2..4 then "small"
    else "large"
    end
  end

  def over_game_limit?
    member_count > GAME_LIMIT
  end

  # One menu covers both kinds of home: "lot-12" is a whole lot, "unit-7" is a unit.
  def home_choice
    if unit_id
      "unit-#{unit_id}"
    elsif save_lot_id
      "lot-#{save_lot_id}"
    end
  end

  def home_choice=(choice)
    kind, id = choice.to_s.split("-")
    self.unit_id = kind == "unit" ? id : nil
    self.save_lot_id = kind == "lot" ? id : nil
  end

  # Rentals and businesses given to this household, plus every rental without an owner
  # if it's the save's default rental owner.
  def owned_lots
    owned = game_save.save_lots.ownable.where(owner_id: id)
    owned = owned.or(game_save.save_lots.rentals.where(owner_id: nil)) if game_save.default_rental_owner_id == id
    owned.order(:name)
  end

  # Makes addresses readable: /households/3-willow-fen
  def to_param
    "#{id}-#{name_in_database.parameterize}"
  end

  private

  def home_is_free
    return if game_save.nil? || home_choice.nil?

    free = unit_id ? Unit.open_to(self).exists?(unit_id) : game_save.save_lots.open_to(self).exists?(save_lot_id)
    errors.add(:base, "That home isn't available. Choose another one.") unless free
  end
end
