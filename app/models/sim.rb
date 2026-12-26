class Sim < ApplicationRecord

  OCCULTS = [
    "Alien", "Fairy", "Ghost", "Imaginary Friend", "Mermaid",
    "Spellcaster", "Unicorn", "Vampire", "Werewolf"
  ].freeze
  OTHER_LIFE_STATES = %w[PlantSim Servo Skeleton].freeze
  LIFE_STATES = [ "Sim", *OCCULTS, *OTHER_LIFE_STATES ].freeze

  # Suggestions only. Players can type their own.
  PRONOUNS = [ "She / her", "He / him", "They / them" ].freeze

  # What each part of a Sim's page can look like. The first choice of each is the standard one, and the CSS is in looks.css.
  LOOKS = {
    look_colors: { "standard" => "Standard", "grape" => "Grape", "cherry" => "Cherry", "forest" => "Forest",
                   "ocean" => "Ocean", "sunset" => "Sunset", "midnight" => "Midnight", "cocoa" => "Cocoa" },
    look_background: { "dots" => "Dots", "checks" => "Checks", "stripes" => "Stripes", "stars" => "Stars",
                       "hearts" => "Hearts", "diamonds" => "Diamonds", "bricks" => "Bricks", "plain" => "Plain" },
    look_letters: { "cutout" => "Cut-out", "typewriter" => "Typewriter", "bubble" => "Bubble", "handwritten" => "Handwritten" }
  }.freeze

  belongs_to :game_save
  belongs_to :household, optional: true
  belongs_to :career, optional: true
  belongs_to :school_activity, class_name: "Career", optional: true
  belongs_to :degree, optional: true
  belongs_to :aspiration, optional: true
  has_many :club_memberships
  has_many :clubs, through: :club_memberships
  has_many :led_clubs, class_name: "Club", foreign_key: :leader_id, inverse_of: :leader
  has_one :dynasty_membership
  has_one :dynasty, through: :dynasty_membership
  has_many :small_businesses, foreign_key: :owner_id, inverse_of: :owner
  has_many :sim_traits, dependent: :delete_all
  has_many :traits, -> { order(:name) }, through: :sim_traits
  # Each pair of Sims is saved once, from either side, so see all_relationships for both. Removed with the Sim by the database.
  has_many :relationships, inverse_of: :sim
  has_many :reverse_relationships, class_name: "Relationship", foreign_key: :other_sim_id, inverse_of: :other_sim
  # Highest level first, then by name. Removed with the Sim by the database.
  has_many :sim_skills, -> { includes(:skill).order(level: :desc).order(Skill.arel_table[:name].asc).references(:skill) }, inverse_of: :sim

  enum :age,
       { infant: "infant", toddler: "toddler", child: "child", teen: "teen",
         young_adult: "young_adult", adult: "adult", elder: "elder" },
       validate: true

  UNIVERSITIES = { "britechester" => "University of Britechester", "foxbury" => "Foxbury Institute" }.freeze
  GROWN_UP = %w[young_adult adult elder].freeze

  # How many Personality/CAS traits the game allows at each age. More only gets a reminder, for players with mods.
  CAS_LIMITS = { "infant" => 1, "toddler" => 1, "child" => 1, "teen" => 2, "young_adult" => 3, "adult" => 3, "elder" => 3 }.freeze

  # Prefixed, so "not_enrolled" doesn't clash with the not_ shortcuts Rails makes for each option
  enum :university_status, { not_enrolled: "not_enrolled", enrolled: "enrolled", graduated: "graduated" }, prefix: :university, validate: true
  enum :university, UNIVERSITIES.keys.index_by(&:itself), prefix: :at, validate: { allow_nil: true }

  scope :by_name, -> { order(arel_table[:first_name].lower, arel_table[:last_name].lower, :id) }
  scope :grown_up, -> { where(age: GROWN_UP) }

  # Relationship status comes from relationships: the most committed romance a Sim has, in this order.
  # These labels read the same from both sides, so either Sim in the pair has the same status.
  STATUSES = { "Spouse" => "Married", "Engaged" => "Engaged", "Promised" => "Promised", "Partner" => "Partnered", "Late spouse" => "Widowed" }.freeze
  COUPLE_TYPES = %w[Spouse Engaged Partner].freeze # the "Married or partnered" count, for young adults and older
  STATUS_FILTERS = { "married" => %w[Spouse], "engaged" => %w[Engaged], "partnered" => %w[Partner Promised] }.freeze

  scope :with_partner, ->(types) { where(partner_condition(types)) }
  scope :without_partner, ->(types) { where.not(partner_condition(types)) }
  # Teens and older without a spouse, fiancé, promise or partner
  scope :single, -> { where.not(age: RelationshipType::YOUNG).without_partner(%w[Spouse Engaged Promised Partner]) }
  scope :occult, -> { where(life_state: OCCULTS) }
  scope :without_household, -> { where(household_id: nil) }
  scope :without_dynasty, -> { where.not(id: DynastyMembership.select(:sim_id)) }

  normalizes :first_name, :last_name, :pronouns, :occupation, with: ->(text) { text.squish.presence }

  # A typed-in job is only for the self-employed.
  before_validation { self.occupation = nil unless career&.self_employed? }
  before_validation :tidy_university

  validates :first_name, presence: true
  validates :first_name, :last_name, :pronouns, :occupation, length: { maximum: 100 }
  validates :life_state, inclusion: { in: LIFE_STATES }
  LOOKS.each { |part, choices| validates part, inclusion: { in: choices.keys } }
  validates :career, presence: true, if: :career_id
  validates :school_activity, presence: true, if: :school_activity_id
  validate :jobs_and_activities_in_their_place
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
    sims = case filters[:relationship]
           when "couple" then sims.grown_up.with_partner(COUPLE_TYPES)
           when "single" then sims.single
           when *STATUS_FILTERS.keys then sims.with_partner(STATUS_FILTERS[filters[:relationship]])
           else sims
           end

    sims = case filters[:university].presence
           when nil then sims
           when *university_statuses.keys then sims.where(university_status: filters[:university])
           when *UNIVERSITIES.keys then sims.where.not(university_status: "not_enrolled").where(university: filters[:university])
           else sims
           end

    sims = case filters[:activity].presence
           when nil then sims
           when "any" then sims.where.not(school_activity_id: nil)
           when "none" then sims.where(school_activity_id: nil)
           else sims.where(school_activity_id: filters[:activity])
           end

    case filters[:career].presence
    when nil then sims
    when "employed" then sims.grown_up.where.not(career_id: nil)
    when "none" then sims.where(career_id: nil)
    else sims.where(career_id: filters[:career])
    end
  end

  # The job and activity the game wouldn't allow at this age, for a warning. Mods can allow them, so they still save.
  def misfits
    [ career, school_activity ].compact.reject { |choice| choice.fits?(age) }
  end

  validate :traits_go_together, on: :create

  def cas_traits = traits.select(&:cas?)
  def earned_traits = traits.reject(&:cas?)
  def cas_limit = CAS_LIMITS.fetch(age)

  # Traits the game wouldn't allow without mods: too many CAS traits, or ones for another age
  def trait_warnings
    warnings = []
    if cas_traits.size > cas_limit
      warnings << "#{first_name} has #{cas_traits.size} Personality/CAS traits, and the game allows #{cas_limit} for #{age_plural}."
    end
    misfits = traits.reject { |trait| trait.fits?(age) }.map(&:name)
    warnings << "#{misfits.to_sentence} #{misfits.one? ? "isn't" : "aren't"} available to #{age_plural} in the game." if misfits.any?
    warnings
  end

  # Skills a Sim's age couldn't learn in the game, such as Logic for a child
  def skill_warnings
    misfits = sim_skills.map(&:skill).reject { |skill| skill.fits?(age) }.map(&:name)
    return [] if misfits.empty?

    [ "#{misfits.to_sentence} #{misfits.one? ? "isn't a skill" : "aren't skills"} #{age_plural} can learn in the game." ]
  end

  # From Change skills: { skill_id => level }, where a blank level means the Sim doesn't have that skill
  def set_skill_levels(levels)
    transaction do
      levels.each do |skill_id, level|
        sim_skill = SimSkill.find_or_initialize_by(sim: self, skill_id: skill_id)
        level.present? ? sim_skill.update!(level: level) : (sim_skill.destroy! if sim_skill.persisted?)
      end
    end
    sim_skills.reset
    true
  rescue ActiveRecord::RecordInvalid => error
    errors.add(:base, error.record.errors.full_messages.to_sentence)
    false
  end

  # Both sides of every relationship, grouped as on the card: { "family" => [...], "friendship" => [...], "romance" => [...] }
  def relationships_by_kind
    rows = Relationship.involving(self).includes(:relationship_type, :sim, :other_sim).to_a
    RelationshipType::KINDS.index_with do |kind|
      rows.select { |row| row.kind == kind }.sort_by { |row| [ row.type_for(self).position, row.other_than(self).name.to_s ] }
    end
  end

  def relationship_warnings
    Relationship.involving(self).includes(:relationship_type, :sim, :other_sim).filter_map(&:age_warning)
  end

  def young? = age.in?(RelationshipType::YOUNG)

  # The relationship behind the status, such as a spouse, or nil when single
  def partner_relationship
    Relationship.involving(self).joins(:relationship_type).where(relationship_types: { name: STATUSES.keys })
                .includes(:relationship_type, :sim, :other_sim).min_by { |row| STATUSES.keys.index(row.relationship_type.name) }
  end

  # "Married", "Engaged", "Promised", "Partnered", "Widowed", "Single", or "Not applicable" for children and younger
  def relationship_status = Sim.relationship_statuses_for([ self ])[id]

  def married? = relationship_status == "Married"

  # Statuses for a list of Sims in two queries, for the Sims list and exports: { sim_id => "Married" }
  def self.relationship_statuses_for(sims)
    ids = sims.map(&:id)
    found = Relationship.joins(:relationship_type).where(relationship_types: { name: STATUSES.keys })
                        .where(sim_id: ids).or(Relationship.joins(:relationship_type).where(relationship_types: { name: STATUSES.keys }).where(other_sim_id: ids))
                        .pluck(:sim_id, :other_sim_id, "relationship_types.name")
    best = Hash.new { |hash, key| hash[key] = [] }
    found.each { |one, two, type| best[one] << type; best[two] << type }

    sims.to_h do |sim|
      type = best[sim.id].min_by { |name| STATUSES.keys.index(name) }
      [ sim.id, sim.young? ? "Not applicable" : STATUSES.fetch(type, "Single") ]
    end
  end

  # SQL for "this Sim is on either side of one of these romances"
  def self.partner_condition(types)
    pairs = Relationship.joins(:relationship_type).where(relationship_types: { name: types })
    Arel.sql("(sims.id IN (#{pairs.select(:sim_id).to_sql}) OR sims.id IN (#{pairs.select(:other_sim_id).to_sql}))")
  end

  def age_plural
    { "child" => "children" }.fetch(age) { age.humanize.downcase.pluralize }
  end

  # "Grape, Stars, Bubble" for exports, or nothing for the standard look
  def look_summary
    names = LOOKS.map { |part, choices| choices[self[part]] }
    names.join(", ") unless names == LOOKS.values.map { |choices| choices.values.first }
  end

  # Reads a summary back from an export. Anything it doesn't know stays standard.
  def self.look_from(summary)
    names = summary.to_s.split(",").map { |name| Import.simplify(name) }
    LOOKS.transform_values { |choices| choices.keys.find { |key| Import.simplify(choices[key]).in?(names) } }.compact
  end

  # Who comes before and after this Sim, for the links at the bottom of their page. It goes round in a circle:
  # everyone in their household, or the whole save for a Sim who lives alone. Nothing for the only Sim in a save.
  def webring
    housemates = household ? household.sims.by_name.to_a : []
    ring = housemates.many? ? housemates : game_save.sims.by_name.select(:id, :first_name, :last_name).to_a
    return unless ring.many?

    place = ring.index { |sim| sim.id == id }
    { name: (housemates.many? ? household : game_save).name, previous: ring[place - 1], next: ring[(place + 1) % ring.size] }
  end

  def grown_up? = age.in?(GROWN_UP)
  def studying? = university_enrolled? || university_graduated?
  def university_name = UNIVERSITIES[university]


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

  # As in the game, which won't let these be picked together. Changing an existing Sim's traits is checked in SimSectionsController.
  def traits_go_together
    clashes = Trait.clashes(traits.to_a)
    errors.add(:base, Trait.clash_sentence(clashes)) if clashes.any?
  end

  # Not enrolled means no school or degree. Distinguished only where the school specializes in the degree.
  # University is for young adults and older, and its activities only while enrolled
  def tidy_university
    self.university_status = "not_enrolled" unless grown_up?
    self.university = self.degree = nil if university_not_enrolled?
    self.distinguished = false unless degree&.distinguished_at?(university)
    self.honors = false unless university_graduated?
    self.school_activity = nil if school_activity&.kind == "University activity" && !university_enrolled?
  end

  def jobs_and_activities_in_their_place
    errors.add(:career, "must be a job. Choose activities under School activity.") if career&.activity?
    errors.add(:school_activity, "must be an after-school or university activity") if school_activity && !school_activity.activity?
  end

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
