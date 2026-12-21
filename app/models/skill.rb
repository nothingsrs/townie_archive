class Skill < ApplicationRecord
  validates :name, :pack, presence: true
end
