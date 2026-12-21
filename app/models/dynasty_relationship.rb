# An alliance or a rivalry between two dynasties. It goes both ways, so each pair has one row.
class DynastyRelationship < ApplicationRecord
  NAMES = { "ally" => "alliance", "rival" => "rivalry" }.freeze

  belongs_to :dynasty
  belongs_to :other, class_name: "Dynasty"

  enum :kind, { ally: "ally", rival: "rival" }, validate: true

  # Always in the same order, so a pair can't be saved twice
  before_validation { self.dynasty, self.other = other, dynasty if dynasty && other && dynasty.id > other.id }

  validates :other_id, uniqueness: { scope: :dynasty_id, message: "is already an ally or a rival" }
  validate :two_dynasties_in_one_save

  private

  def two_dynasties_in_one_save
    return if dynasty != other && dynasty&.game_save_id == other&.game_save_id

    errors.add(:base, "Choose another dynasty in this save")
  end
end
