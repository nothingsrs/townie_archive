class SimTrait < ApplicationRecord
  belongs_to :sim
  belongs_to :trait

  validates :trait_id, uniqueness: { scope: :sim_id }
end
