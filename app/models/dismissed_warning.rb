# A warning the player has hidden. It stays hidden for as long as its situation is the same.
class DismissedWarning < ApplicationRecord
  belongs_to :user

  validates :key, :situation, presence: true, length: { maximum: 100 }
end
