# A lot as it comes with the game. Players edit their own copy, a SaveLot.
class Lot < ApplicationRecord
  belongs_to :world
  belongs_to :neighbourhood, optional: true
  belongs_to :lot_type, optional: true
  has_many :save_lots

  validates :name, presence: true

  # The game doesn't let apartments become anything else. Penthouses are Residential lots, so they can change.
  def fixed_type? = lot_type&.apartment? || false
end
