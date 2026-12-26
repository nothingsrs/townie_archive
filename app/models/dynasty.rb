class Dynasty < ApplicationRecord
  include HasPhoto

  MAX_GENERATION = 999
  LEVELS = (1..10) # for prestige and unity
  MAX_CHOICES = 3  # for ideals, and for skills

  IDEALS = %w[
    Artistic Bold Caring Connoisseur Devious Diplomatic Hardworking
    Jolly Mysterious Nature-Loving Passionate Scholarly Vicious
  ].freeze

  # Pairs the game doesn't allow together
  CLASHES = [
    %w[Caring Devious], %w[Caring Vicious], %w[Connoisseur Hardworking], %w[Connoisseur Nature-Loving],
    %w[Diplomatic Vicious], %w[Hardworking Jolly], %w[Jolly Mysterious]
  ].freeze

  MEMBER_COUNT = "(SELECT COUNT(*) FROM dynasty_memberships WHERE dynasty_memberships.dynasty_id = dynasties.id)".freeze

  SORTS = { "prestige" => "Prestige, high to low", "unity" => "Unity, high to low",
            "name" => "Name, A to Z", "name_desc" => "Name, Z to A",
            "largest" => "Most members", "smallest" => "Fewest members" }.freeze

  belongs_to :game_save
  has_many :dynasty_memberships, dependent: :delete_all
  has_many :sims, through: :dynasty_memberships

  # The first head, chosen while adding a dynasty. After that, roles change one member at a time.
  attr_accessor :head_id

  normalizes :name, with: ->(name) { name.squish }
  normalizes :ideals, :skills, with: ->(names) { names.compact_blank.uniq.sort }
  validates :name, presence: true, length: { maximum: 100 }
  validates :generation, numericality: { only_integer: true, in: 1..MAX_GENERATION }
  validates :prestige, :unity, inclusion: { in: LEVELS, message: "must be from 1 to 10" }
  validates :ideals, :skills, length: { maximum: MAX_CHOICES, message: "can have up to 3 choices" }
  validate :ideals_are_in_the_game, :ideals_go_together, if: :ideals_changed?
  validate :skills_are_in_the_game, if: :skills_changed?
  validate :first_head_is_free, on: :create, if: -> { head_id.present? }

  after_create -> { dynasty_memberships.create!(sim_id: head_id, role: "head") }, if: -> { head_id.present? }

  scope :sorted, ->(sort) {
    by_name = arel_table[:name].lower

    case sort
    when "name" then order(by_name, :id)
    when "name_desc" then order(by_name.desc, :id)
    when "largest" then order(Arel.sql("#{MEMBER_COUNT} DESC"), by_name, :id)
    when "smallest" then order(Arel.sql("#{MEMBER_COUNT} ASC"), by_name, :id)
    when "unity" then order(unity: :desc).order(by_name, :id)
    else order(prestige: :desc).order(by_name, :id)
    end
  }

  # Narrows the dynasty list. Blank filters are ignored.
  def self.matching(filters)
    dynasties = all
    dynasties = dynasties.where("dynasties.name ILIKE ?", "%#{sanitize_sql_like(filters[:q].squish)}%") if filters[:q].present?
    dynasties = dynasties.where("? = ANY(dynasties.ideals)", filters[:ideal]) if filters[:ideal].present?
    dynasties = dynasties.where("? = ANY(dynasties.skills)", filters[:skill]) if filters[:skill].present?
    dynasties
  end

  # The ideals that can't be combined with this one
  def self.clashes_with(ideal)
    CLASHES.select { |pair| pair.include?(ideal) }.flatten - [ ideal ]
  end

  # Dynasties from before this rule can still have a clash
  def clashing_ideals = CLASHES.select { |pair| (pair - ideals).empty? }

  def head = member_with("head")
  def heir = member_with("heir")

  # Alliances and rivalries, whichever dynasty they were added from
  def relationships
    DynastyRelationship.where(dynasty_id: id).or(DynastyRelationship.where(other_id: id))
  end

  def allies = tied_to("ally")
  def rivals = tied_to("rival")

  # Dynasties in the same save that aren't an ally or a rival yet
  def untied
    game_save.dynasties.where.not(id: [ id, *relationships.pluck(:dynasty_id, :other_id).flatten ])
  end

  # Makes addresses readable: /dynasties/2-hartwell-legacy
  def to_param
    "#{id}-#{name_in_database.parameterize}"
  end

  private

  def tied_to(kind)
    ids = relationships.where(kind: kind).pluck(:dynasty_id, :other_id).flatten - [ id ]
    Dynasty.where(id: ids).sorted("name").includes(dynasty_memberships: :sim)
  end

  def ideals_are_in_the_game
    errors.add(:ideals, "must come from the list") if (ideals - IDEALS).any?
  end

  def ideals_go_together
    clashing_ideals.each { |pair| errors.add(:base, "#{pair.to_sentence} can't be combined") }
  end

  def skills_are_in_the_game
    errors.add(:skills, "must come from the list") if (skills - Skill.where(name: skills).pluck(:name)).any?
  end

  def member_with(role)
    dynasty_memberships.find { |membership| membership.role == role }&.sim
  end

  def first_head_is_free
    return if game_save&.sims&.without_dynasty&.exists?(head_id)

    errors.add(:base, "That Sim isn't available. Choose one who isn't in a dynasty yet.")
  end
end
