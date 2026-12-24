# A trait from the game. Personality, toddler and infant traits are the ones picked in Create a Sim (CAS),
# which the game limits by age. Reward and bonus traits are earned, or come with an aspiration, and have no limit.
class Trait < ApplicationRecord
  KINDS = { "personality" => "Personality", "toddler" => "Toddler", "infant" => "Infant", "reward" => "Reward", "bonus" => "Bonus" }.freeze
  CAS_KINDS = %w[personality toddler infant].freeze

  has_many :sim_traits, dependent: :delete_all

  validates :name, :pack, presence: true
  validates :kind, inclusion: { in: KINDS.keys }
  validates :name, uniqueness: { scope: :kind }

  scope :cas, -> { where(kind: CAS_KINDS) }
  scope :earned, -> { where.not(kind: CAS_KINDS) }

  # Pairs of names that can't go together, such as [ "Evil", "Good" ]. Only Personality/CAS traits conflict.
  def self.clashes(traits)
    cas = traits.select(&:cas?)
    names = cas.map(&:name)
    cas.flat_map { |trait| (trait.conflicts & names).map { |other| [ trait.name, other ].sort } }.uniq.sort
  end

  def self.clash_sentence(pairs)
    "#{pairs.map { |pair| pair.join(" and ") }.to_sentence} can't be combined in the game."
  end

  def cas? = kind.in?(CAS_KINDS)
  def fits?(age) = ages.include?(age)

  # The heading it's listed under in the picker
  def group = category.presence || KINDS.fetch(kind)
end
