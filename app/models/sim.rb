class Sim < ApplicationRecord
  include GalleryLink

  OCCULTS = [
    "Alien", "Fairy", "Ghost", "Imaginary Friend", "Mermaid",
    "Spellcaster", "Unicorn", "Vampire", "Werewolf"
  ].freeze
  OTHER_LIFE_STATES = %w[PlantSim Servo Skeleton].freeze
  LIFE_STATES = [ "Sim", *OCCULTS, *OTHER_LIFE_STATES ].freeze

  # Suggestions only. Players can type their own.
  PRONOUNS = [ "She / her", "He / him", "They / them" ].freeze

  belongs_to :game_save
  belongs_to :household, optional: true
  belongs_to :career, optional: true
  belongs_to :aspiration, optional: true
  has_many :club_memberships
  has_many :clubs, through: :club_memberships
  has_many :led_clubs, class_name: "Club", foreign_key: :leader_id, inverse_of: :leader
  has_one :dynasty_membership
  has_one :dynasty, through: :dynasty_membership
  has_many :small_businesses, foreign_key: :owner_id, inverse_of: :owner

  enum :age,
       { infant: "infant", toddler: "toddler", child: "child", teen: "teen",
         young_adult: "young_adult", adult: "adult", elder: "elder" },
       validate: true

  enum :relationship_status,
       { single: "single", partnered: "partnered", married: "married", not_applicable: "not_applicable" },
       validate: true

  scope :by_name, -> { order(arel_table[:first_name].lower, arel_table[:last_name].lower, :id) }
  scope :grown_up, -> { where(age: %w[young_adult adult elder]) }
  scope :occult, -> { where(life_state: OCCULTS) }
  scope :without_household, -> { where(household_id: nil) }
  scope :without_dynasty, -> { where.not(id: DynastyMembership.select(:sim_id)) }

  normalizes :first_name, :last_name, :pronouns, :occupation, with: ->(text) { text.squish.presence }

  # Relationship status doesn't apply to children, and a typed-in job is only for the self-employed.
  before_validation { self.relationship_status = "not_applicable" if infant? || toddler? || child? }
  before_validation { self.occupation = nil unless career&.self_employed? }

  validates :first_name, presence: true
  validates :first_name, :last_name, :pronouns, :occupation, length: { maximum: 100 }
  validates :life_state, inclusion: { in: LIFE_STATES }
  validates :career, presence: true, if: :career_id
  validates :aspiration, presence: true, if: :aspiration_id
  validate :household_is_in_the_same_save, if: -> { household_id && household_id_changed? }

  # Their home business comes with them
  after_save -> { SaveLot.mark_home_business(household&.save_lot_id) }, if: :saved_change_to_household_id?

  # The Household menu also has "new", which adds a household with just a name
  attr_accessor :new_household_name
  before_save :add_new_household, if: -> { @new_household }

  def household_choice = @new_household ? "new" : household_id

  def household_choice=(choice)
    @new_household = choice == "new"
    self.household_id = @new_household ? nil : choice
  end

  # Narrows the Sim list. Blank filters are ignored.
  def self.matching(filters)
    sims = all

    if filters[:q].present?
      sims = sims.where("CONCAT_WS(' ', sims.first_name, sims.last_name) ILIKE ?", "%#{sanitize_sql_like(filters[:q].squish)}%")
    end

    if filters[:life_state].present?
      sims = filters[:life_state] == "occult" ? sims.occult : sims.where(life_state: filters[:life_state])
    end

    if filters[:club].present?
      memberships = %w[any none].include?(filters[:club]) ? ClubMembership.all : ClubMembership.where(club_id: filters[:club])
      in_club = { id: memberships.select(:sim_id) }
      sims = filters[:club] == "none" ? sims.where.not(in_club) : sims.where(in_club)
    end

    if filters[:dynasty].present?
      sims =
        case filters[:dynasty]
        when "none" then sims.without_dynasty
        when "any" then sims.where(id: DynastyMembership.select(:sim_id))
        else sims.where(id: DynastyMembership.where(dynasty_id: filters[:dynasty]).select(:sim_id))
        end
    end

    sims = sims.where(age: filters[:age]) if filters[:age].present?

    if filters[:household].present?
      sims = filters[:household] == "none" ? sims.without_household : sims.where.not(household_id: nil)
    end

    # "couple" and "employed" match the stats cards, which only count young adults and older
    if filters[:relationship] == "couple"
      sims = sims.grown_up.where(relationship_status: %w[married partnered])
    elsif filters[:relationship].present?
      sims = sims.where(relationship_status: filters[:relationship])
    end

    case filters[:career].presence
    when nil then sims
    when "employed" then sims.grown_up.where.not(career_id: nil)
    when "none" then sims.where(career_id: nil)
    else sims.where(career_id: filters[:career])
    end
  end

  def name
    [ first_name, last_name ].compact.join(" ")
  end

  # The saved name, for titles and addresses while a form has unsaved changes
  def name_in_database
    [ first_name_in_database, last_name_in_database ].compact.join(" ")
  end

  # Makes addresses readable: /sims/8-odessa-hartwell
  def to_param
    "#{id}-#{name_in_database.parameterize}"
  end

  private

  # Left blank, it's named after the Sim, like the game does
  def add_new_household
    name = new_household_name.to_s.squish.presence || last_name || first_name
    self.household = Household.create!(game_save: game_save, name: name.first(100))
    @new_household = false
  end

  def household_is_in_the_same_save
    errors.add(:base, "That household isn't in this save") unless household&.game_save_id == game_save_id
  end
end
