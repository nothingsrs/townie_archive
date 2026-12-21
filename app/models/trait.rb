# Only the traits that clubs can require, for now.
class Trait < ApplicationRecord
  validates :name, :category, :pack, presence: true
end
