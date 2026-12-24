# A relationship label from the game, such as Parent or Best friend. Each one is how the other Sim is shown,
# and "reverse" is the label the other Sim's page uses: a Parent on one page is a Child on the other.
class RelationshipType < ApplicationRecord
  KINDS = %w[family friendship romance].freeze

  has_many :relationships, dependent: :restrict_with_error

  validates :name, :feminine, :masculine, :reverse_name, :pack, presence: true
  validates :kind, inclusion: { in: KINDS }

  scope :ordered, -> { order(:position) }

  def reverse
    @reverse ||= RelationshipType.find_by!(name: reverse_name)
  end

  def fits?(age) = ages.include?(age)

  YOUNG = %w[infant toddler child].freeze

  # The one firm rule: no romance for children and younger, or between a teen and an adult
  def allowed_between?(one, two)
    return true unless kind == "romance"

    [ one, two ].none? { |sim| YOUNG.include?(sim.age) } && one.teen? == two.teen?
  end

  # Whether the game itself allows this label for both Sims' ages. If not, it still saves, with a reminder.
  def fits_both?(one, two) = fits?(one.age) && fits?(two.age)

  # How a Sim is shown with this label: gendered for she and he pronouns, the plain name for anyone else
  def label_for(sim)
    case sim.pronouns.to_s.downcase
    when /\Ashe\b/ then feminine
    when /\Ahe\b/ then masculine
    else name
    end
  end
end
