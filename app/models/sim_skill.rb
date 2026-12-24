class SimSkill < ApplicationRecord
  belongs_to :sim
  belongs_to :skill

  validates :skill_id, uniqueness: { scope: :sim_id }
  validates :level, numericality: { only_integer: true, greater_than: 0 }
  validate :within_the_skill

  def maxed? = level >= skill.max_level

  private

  def within_the_skill
    errors.add(:level, "can't be more than #{skill.max_level} for #{skill.name}") if skill && level.to_i > skill.max_level
  end
end
