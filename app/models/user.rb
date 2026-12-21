class User < ApplicationRecord
  include EmailConfirmation
  has_secure_password

  has_many :sessions, dependent: :destroy
  has_many :game_saves, dependent: :destroy
  has_many :mods, dependent: :destroy
  has_many :feedbacks, dependent: :delete_all

  belongs_to :current_game_save, class_name: "GameSave", optional: true

  validates :email_address, presence: true, uniqueness: true,
            format: { with: URI::MailTo::EMAIL_REGEXP }
  validates :password, length: { minimum: 8 }, allow_nil: true
  validates :name, presence: true, length: { maximum: 50 }
  validates :terms, acceptance: true

  normalizes :email_address, with: ->(e) { e.strip.downcase }
  normalizes :name, with: ->(name) { name.squish }

  after_create :create_default_save

  def open_save
    current_game_save || game_saves.order(:created_at).first
  end

  before_save -> { self.password_changed_at = Time.current }, if: :password_digest_changed?

end

private

def create_default_save
  save = game_saves.create!(name: GameSave::DEFAULT_NAME)
  update_column(:current_game_save_id, save.id)
end