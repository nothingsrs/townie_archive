class Pet < ApplicationRecord
  include HasPhoto

  belongs_to :household

  enum :species,
       { dog: "dog", cat: "cat", horse: "horse", small_pet: "small_pet" },
       validate: true

  normalizes :name, :breed, with: ->(text) { text.squish }
  validates :name, presence: true, length: { maximum: 100 }
  validates :breed, length: { maximum: 100 }
end
