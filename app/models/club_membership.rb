class ClubMembership < ApplicationRecord
  belongs_to :club
  belongs_to :sim

  validates :sim_id, uniqueness: { scope: :club_id }
  validate :sim_and_club_share_a_save

  def leader?
    club.leader_id == sim_id
  end

  private

  def sim_and_club_share_a_save
    errors.add(:base, "That Sim isn't in this save") unless sim&.game_save_id == club&.game_save_id
  end
end
