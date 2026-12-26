# A note a player leaves in the public guestbook. Nobody else sees it until it's approved, under Behind the scenes.
class GuestbookNote < ApplicationRecord
  MAX_LENGTH = 300
  STATUSES = { "waiting" => "Waiting", "showing" => "Showing", "hidden" => "Hidden" }.freeze
  COLORS = { "yellow" => "Yellow", "sky" => "Blue", "light-pink" => "Pink", "mint" => "Green", "lilac" => "Purple" }.freeze

  # Web addresses, with or without the https part. Approving each note catches anything sneakier.
  LINK = %r{https?:|www\.|\b[a-z0-9-]+\.(com|net|org|io|gg|xyz|dev|ly|ru|tv|uk|ca)\b}i

  belongs_to :user

  enum :status, STATUSES.keys.index_by(&:to_sym), prefix: true, validate: true

  normalizes :name, :message, with: ->(text) { text.squish }

  validates :message, presence: { message: "can't be empty" }, length: { maximum: MAX_LENGTH }
  validates :name, presence: true, length: { maximum: 50 }
  validates :color, inclusion: { in: COLORS.keys }
  validate :has_no_links

  scope :newest_first, -> { order(created_at: :desc, id: :desc) }

  after_create_commit -> { GuestbookMailer.signed(self).deliver_later if Site::EMAIL }

  def self.human_attribute_name(attribute, options = {})
    { "name" => "Name to show", "message" => "Your note", "color" => "Paper color" }[attribute.to_s] || super
  end

  private

  def has_no_links
    errors.add(:base, "Links aren't allowed in the guestbook") if [ name, message ].any? { |text| text.to_s.match?(LINK) }
  end
end
