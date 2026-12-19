class GameSave < ApplicationRecord
  DEFAULT_NAME = "Default save"

  belongs_to :user

  enum :starting_season,
       { spring: "spring", summer: "summer", fall: "fall", winter: "winter" },
       validate: {allow_nil: true}

  normalizes :name, with: ->(name) { name.squish }
  validates :name, presence: true, length: { maximum: 100 }
end
