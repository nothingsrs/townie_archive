# The picture on a Sim's, household's, lot's, club's, dynasty's or pet's page, with what's written on it.
# The browser shrinks each picture before uploading it, and sends a big copy and a small one.
class Photo < ApplicationRecord
  # In addresses, a record is written like "sim/12" or "lot/40"
  KINDS = { "sim" => "Sim", "household" => "Household", "lot" => "SaveLot",
            "club" => "Club", "dynasty" => "Dynasty", "pet" => "Pet" }.freeze

  CONTENT_TYPE = "image/jpeg" # what the browser makes, whatever was chosen
  MAX_SIZE = 3.megabytes      # after shrinking
  MAX_CAPTION = 40

  # What a list of records needs to show small photos without a query for each one
  SMALL = { photo: { small_attachment: :blob } }.freeze

  belongs_to :game_save
  belongs_to :record, polymorphic: true
  has_one_attached :image
  has_one_attached :small

  before_validation -> { self.game_save ||= Photo.save_of(record) }, if: :record

  normalizes :caption, with: ->(caption) { caption.squish.presence }
  validates :caption, length: { maximum: MAX_CAPTION, message: "can be up to #{MAX_CAPTION} characters" }
  validates :focus_x, :focus_y, numericality: { only_integer: true, in: 0..100 }
  validate :both_copies_are_pictures

  # The live website needs somewhere to keep photos first. See config/storage.yml.
  def self.on? = !Rails.env.production? || ENV["R2_BUCKET"].present?

  def self.kind_of(record) = KINDS.key(record.class.name)

  def self.save_of(record) = record.is_a?(Pet) ? record.household.game_save : record.game_save

  # One of this player's own records
  def self.find_record(user, kind, id)
    records = case kind
    when "pet" then Pet.where(household: Household.where(game_save: user.game_saves))
    when *KINDS.keys then KINDS[kind].constantize.where(game_save: user.game_saves)
    else raise ActiveRecord::RecordNotFound
    end
    records.find(id)
  end

  # The bucket is private, so each address is signed and stops working after two days.
  # It stays the same all day, so browsers don't download the same picture twice.
  def url(size = :image)
    public_send(size).url(expires_in: 2.days, time: Time.now.utc.beginning_of_day)
  end

  private

  def both_copies_are_pictures
    copies = [ image, small ]

    if !copies.all?(&:attached?)
      errors.add(:base, "Choose a photo first")
    elsif copies.any? { |copy| copy.content_type != CONTENT_TYPE }
      errors.add(:base, "That file isn't a photo we can use. Try a JPG or PNG.")
    elsif copies.any? { |copy| copy.byte_size > MAX_SIZE }
      errors.add(:base, "That photo is too big")
    end
  end
end
