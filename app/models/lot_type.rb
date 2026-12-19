class LotType < ApplicationRecord
  validates :name, :category, presence: true
end
