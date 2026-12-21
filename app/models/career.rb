class Career < ApplicationRecord
  SELF_EMPLOYED = "Self-Employed"

  validates :name, :kind, :pack, presence: true

  def self_employed?
    name == SELF_EMPLOYED
  end
end
