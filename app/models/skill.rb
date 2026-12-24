# A skill from the game. Toddlers and children have their own skills; teens and older share the rest.
class Skill < ApplicationRecord
  has_many :sim_skills, dependent: :restrict_with_error

  validates :name, :pack, presence: true
  validates :max_level, numericality: { only_integer: true, greater_than: 0 }

  def fits?(age) = ages.include?(age)
  def levels = 1..max_level
end
