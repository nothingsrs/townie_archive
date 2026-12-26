class User < ApplicationRecord
  include EmailConfirmation
  include SiteLook
  has_secure_password

  has_many :sessions, dependent: :destroy
  has_many :identities, dependent: :delete_all
  has_many :game_saves, dependent: :destroy
  has_many :mods, dependent: :destroy
  has_many :feedbacks, dependent: :delete_all
  has_many :guestbook_notes, dependent: :delete_all

  belongs_to :current_game_save, class_name: "GameSave", optional: true

  validates :email_address, presence: true, uniqueness: true,
            format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :password, length: { minimum: 8 }, allow_nil: true
  validates :name, presence: true, length: { maximum: 50 }
  validates :terms, acceptance: true

  normalizes :email_address, with: ->(e) { e.strip.downcase }
  normalizes :name, with: ->(name) { name.squish }

  before_save :note_password_change, if: :password_digest_changed?
  after_create :create_default_save

  # An account made with Discord. It gets a long random password nobody knows, so it can only
  # sign in with Discord until the player chooses a password of their own.
  def self.new_from_login(provider:, uid:, name:, email_address:, terms:)
    new(name: name, email_address: email_address, terms: terms, email_confirmed_at: Time.current).tap do |user|
      user.password = SecureRandom.base58(48)
      user.password_set = false
      user.identities.build(provider: provider, uid: uid)
    end
  end

  def open_save
    current_game_save || game_saves.order(:created_at).first
  end

  def login_for(provider) = identities.find { |identity| identity.provider == provider }

  private

  def note_password_change
    return if new_record? && !password_set?

    self.password_changed_at = Time.current
    self.password_set = true
  end

  def create_default_save
    save = game_saves.create!(name: GameSave::DEFAULT_NAME)
    update_column(:current_game_save_id, save.id)
  end
end
