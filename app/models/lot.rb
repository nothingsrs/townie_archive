# A lot as it comes with the game. Players edit their own copy, a SaveLot.
class Lot < ApplicationRecord
  belongs_to :world
  belongs_to :neighbourhood, optional: true
  belongs_to :lot_type, optional: true
  has_many :save_lots

  validates :name, presence: true
end
