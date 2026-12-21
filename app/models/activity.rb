class Activity < ApplicationRecord
  validates :name, :category, :pack, presence: true
end
