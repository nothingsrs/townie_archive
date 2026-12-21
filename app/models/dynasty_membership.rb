# A Sim's place in a dynasty. Each Sim has one at most.
class DynastyMembership < ApplicationRecord
  ONE_EACH = %w[head heir].freeze

  belongs_to :dynasty
  belongs_to :sim

  # In the order members are listed
  enum :role, { head: "head", heir: "heir", member: "member", outcast: "outcast" }, prefix: true, validate: true

  validates :sim_id, uniqueness: { message: "is already in a dynasty" }
  validate :sim_and_dynasty_share_a_save

  # Choosing a new head or heir makes the current one a member
  before_save :make_room, if: -> { role_changed? && ONE_EACH.include?(role) }

  private

  def make_room
    dynasty.dynasty_memberships.where(role: role).where.not(id: id).update_all(role: "member", updated_at: Time.current)
  end

  def sim_and_dynasty_share_a_save
    errors.add(:base, "That Sim isn't in this save") unless sim&.game_save_id == dynasty&.game_save_id
  end
end
