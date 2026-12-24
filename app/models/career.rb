# A job, or an after-school or university activity. Both come from db/seeds/careers.yml.
class Career < ApplicationRecord
  SELF_EMPLOYED = "Self-Employed"
  JOB_KINDS = [ "Full-time", "Active", "Part-time", "Freelance" ].freeze
  ACTIVITY_KINDS = [ "After-school activity", "University activity" ].freeze
  AGE_WORDS = { "infant" => "infants", "toddler" => "toddlers", "child" => "children", "teen" => "teens",
                "young_adult" => "young adults", "adult" => "adults", "elder" => "elders" }.freeze

  scope :jobs, -> { where.not(kind: ACTIVITY_KINDS) }
  scope :activities, -> { where(kind: ACTIVITY_KINDS) }

  validates :name, :kind, :pack, presence: true

  def self_employed? = name == SELF_EMPLOYED
  def activity? = kind.in?(ACTIVITY_KINDS)
  def fits?(age) = ages.include?(age.to_s)

  # "teens and older", "children and teens", "teens only"
  def ages_label
    all = Sim.ages.keys
    first = all.index(ages.first)
    return "#{AGE_WORDS[ages.first]} and older" if first && ages.size > 1 && ages == all[first..]
    return "#{AGE_WORDS[ages.first]} only" if ages.one?

    ages.map { |age| AGE_WORDS[age] }.to_sentence
  end
end
