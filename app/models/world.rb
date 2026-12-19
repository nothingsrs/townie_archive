class World < ApplicationRecord
  has_many :neighbourhoods, -> { order(:position) }
  has_many :lots

  enum :pack_type,
       { base_game: "base_game", expansion: "expansion", game_pack: "game_pack" },
       validate: true

  validates :name, :pack, presence: true

  # Makes addresses readable: /worlds/1-willow-creek
  def to_param
    "#{id}-#{name.parameterize}"
  end
end
