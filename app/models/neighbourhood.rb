class Neighbourhood < ApplicationRecord
  belongs_to :world
  has_many :lots

  validates :name, presence: true
end
