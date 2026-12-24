# A login from another service. "uid" is that service's ID for the player, never their username.
class Identity < ApplicationRecord
  PROVIDERS = { "discord" => "Discord" }.freeze

  belongs_to :user

  validates :provider, inclusion: { in: PROVIDERS.keys }
  validates :uid, presence: true, uniqueness: { scope: :provider }
  validates :provider, uniqueness: { scope: :user_id }

  def provider_name = PROVIDERS[provider]
end
