# Something a Sim needs to join a club, such as an age or a skill level.
# As in the game, values of the same type are alternatives: "Teen" and "Adult" means either one.
class ClubRequirement < ApplicationRecord
  KINDS = {
    "age" => "Age", "career" => "Career", "relationship" => "Relationship status", "wealth" => "Household funds",
    "life_state" => "Life state", "trait" => "Trait", "skill" => "Skill", "celebrity" => "Celebrity level"
  }.freeze

  AGES = {
    "Child" => "child", "Teen" => "teen", "Young adult" => "young_adult", "Adult" => "adult", "Elder" => "elder"
  }.freeze
  ANY_CAREER = "Any career"
  RELATIONSHIPS = [ "Married", "Not married" ].freeze
  WEALTH = { "Poor" => ...10_000, "Middle class" => 10_000..500_000, "Wealthy" => 500_001.. }.freeze
  NON_OCCULT = "Non-occult"
  LIFE_STATES = [ NON_OCCULT, "Alien", "Fairy", "Ghost", "Mermaid", "Spellcaster", "Vampire", "Werewolf" ].freeze
  CELEBRITY_LEVELS = [ "One star", "Two stars", "Three stars", "Four stars", "Five stars" ].freeze
  SKILL_LEVELS = 2..10

  # Sims don't have these yet, so nobody can be checked against them
  NOT_TRACKED = %w[celebrity].freeze

  belongs_to :club

  before_validation { self.level = nil unless kind == "skill" }

  validate :value_is_in_the_game
  validates :level, inclusion: { in: SKILL_LEVELS, message: "must be from 2 to 10" }, if: -> { kind == "skill" }
  validates :value, uniqueness: { scope: %i[club_id kind], message: "is already required" }

  def self.values_for(kind)
    case kind
    when "age" then AGES.keys
    when "career" then [ ANY_CAREER, *Career.jobs.order(:name).pluck(:name) ]
    when "relationship" then RELATIONSHIPS
    when "wealth" then WEALTH.keys
    when "life_state" then LIFE_STATES
    when "trait" then Trait.where(club_requirement: true).order(:name).pluck(:name)
    when "skill" then Skill.where(club_requirement: true).order(:name).pluck(:name)
    when "celebrity" then CELEBRITY_LEVELS
    else []
    end
  end

  # The form has one menu for both, such as "skill:Gardening"
  def choice
    "#{kind}:#{value}" if kind
  end

  def choice=(text)
    self.kind, self.value = text.to_s.split(":", 2)
  end

  # True or false, or nil when there isn't enough information to tell
  def met_by?(sim)
    case kind
    when "age" then sim.age == AGES.fetch(value)
    when "career" then value == ANY_CAREER ? sim.career.present? : sim.career&.name == value
    when "relationship" then sim.married? == (value == "Married")
    when "trait" then sim.traits.any? { |trait| trait.name == value }
    when "skill" then sim.sim_skills.any? { |sim_skill| sim_skill.skill.name == value && sim_skill.level >= level.to_i }
    when "life_state" then value == NON_OCCULT ? Sim::OCCULTS.exclude?(sim.life_state) : sim.life_state == value
    when "wealth"
      funds = sim.household&.funds
      WEALTH.fetch(value).cover?(funds) if funds
    end
  end

  def tracked?
    NOT_TRACKED.exclude?(kind)
  end

  private

  def value_is_in_the_game
    return if self.class.values_for(kind).include?(value)

    errors.add(:base, "Choose a type and a value")
  end
end
