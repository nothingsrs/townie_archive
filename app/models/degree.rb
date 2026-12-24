# A Discover University degree, from db/seeds/degrees.yml
class Degree < ApplicationRecord
  validates :name, presence: true

  def distinguished_at?(school) = distinguished_at.include?(school.to_s)
end
