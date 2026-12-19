# One save's copy of a lot, which the player can change.
class SaveLot < ApplicationRecord
  belongs_to :game_save
  belongs_to :lot
  belongs_to :lot_type, optional: true

  enum :build_status,
       { not_started: "not_started", in_progress: "in_progress", completed: "completed" },
       validate: true

  delegate :world, :neighbourhood, :size, :hidden?, :editable?, to: :lot

  normalizes :name, with: ->(name) { name.squish }
  validates :name, presence: true, length: { maximum: 100 }
  validates :value, numericality: { only_integer: true, greater_than_or_equal_to: 0 }, allow_nil: true
  validate :lot_can_be_edited, on: :update

  private

  def lot_can_be_edited
    errors.add(:base, "#{lot.name} can't be edited") unless editable?
  end
end
