class Aspiration < ApplicationRecord
  validates :name, :category, :age, :pack, presence: true
end
