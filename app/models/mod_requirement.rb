# Marks an entry as needed in one save.
class ModRequirement < ApplicationRecord
  belongs_to :mod
  belongs_to :game_save

  validates :mod_id, uniqueness: { scope: :game_save_id }
  validate :mod_and_save_share_a_player

  private

  def mod_and_save_share_a_player
    errors.add(:base, "That entry isn't in your library") unless mod&.user_id == game_save&.user_id
  end
end
