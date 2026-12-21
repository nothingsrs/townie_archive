# A mod, a piece of CC or a file in a player's library. All their saves share it.
class Mod < ApplicationRecord
  KINDS = { "cc" => "CC", "mod" => "Mod", "file" => "File" }.freeze

  CATEGORIES = [
    "Build/Buy", "CAS", "Default replacement", "Gameplay", "Utility", "Graphics preset",
    "Sim tray file", "Household tray file", "Lot build tray file", "Other"
  ].freeze

  # Websites with a name of their own. Any other shows its address.
  SOURCES = {
    "patreon.com" => "Patreon", "curseforge.com" => "CurseForge",
    "drive.google.com" => "Google Drive", "dropbox.com" => "Dropbox"
  }.freeze

  belongs_to :user
  has_many :mod_requirements
  has_many :mod_attachments

  # Not saved with the entry. The form uses it for "required in the open save".
  attribute :required_here, :boolean

  enum :kind, { cc: "cc", mod: "mod", file: "file" }, prefix: true, validate: true

  scope :by_name, -> { order(arel_table[:name].lower, :id) }
  scope :required_in, ->(game_save) { where(id: ModRequirement.where(game_save: game_save).select(:mod_id)) }
  scope :not_installed, -> { where(installed: false) }

  normalizes :name, with: ->(name) { name.squish }
  normalizes :creator, with: ->(creator) { creator.squish.presence }
  normalizes :url, with: ->(url) {
    url = url.strip.presence
    url && !url.match?(/\A[a-z][a-z0-9+.-]*:/i) ? "https://#{url}" : url
  }

  before_validation { self.source = source_from_url }

  # If it's removed again later, "it isn't installed" is worth a new warning
  after_update -> { DismissedWarning.where(user: user).where("key LIKE ?", "mod_missing-%-#{id}").delete_all },
               if: :saved_change_to_installed?

  validates :name, presence: true, length: { maximum: 200 }
  validates :creator, length: { maximum: 100 }
  validates :category, inclusion: { in: CATEGORIES }
  validates :url, length: { maximum: 2000 }
  validate :url_is_a_web_address, if: :url

  # Narrows the library. Blank filters are ignored.
  def self.matching(filters, game_save)
    mods = all

    if filters[:q].present?
      words = "%#{sanitize_sql_like(filters[:q].squish)}%"
      mods = mods.where("mods.name ILIKE :words OR mods.creator ILIKE :words OR mods.source ILIKE :words", words: words)
    end

    mods = mods.where(kind: filters[:kind]) if filters[:kind].present?
    mods = mods.where(category: filters[:category]) if filters[:category].present?
    mods = mods.where(source: filters[:source] == "none" ? nil : filters[:source]) if filters[:source].present?
    mods = mods.where(installed: filters[:status] == "installed") if filters[:status].present?

    case filters[:used_by]
    when "general"
      mods = mods.where.not(id: ModAttachment.select(:mod_id))
    when *ModAttachment::KINDS.keys
      attached = ModAttachment.in_save(game_save).where.not(ModAttachment::COLUMNS[filters[:used_by]] => nil)
      mods = mods.where(id: attached.select(:mod_id))
    end

    case filters[:importance]
    when "required" then mods.required_in(game_save)
    when "optional" then mods.where.not(id: required_in(game_save))
    else mods
    end
  end

  def required_in?(game_save)
    mod_requirements.exists?(game_save: game_save)
  end

  def require_in(game_save, required)
    if required
      mod_requirements.find_or_create_by!(game_save: game_save)
    else
      mod_requirements.where(game_save: game_save).delete_all
    end
  end

  # Makes addresses readable: /mods/4-cottage-clutter-pack
  def to_param
    "#{id}-#{name_in_database.parameterize}"
  end

  private

  def source_from_url
    host = url.to_s[%r{\Ahttps?://([^/?#:\s]+)}i, 1]&.downcase&.delete_prefix("www.")
    return unless host
    return "Sims 4 Gallery" if host == "ea.com" && url.include?("gallery")

    SOURCES.find { |site, _| host == site || host.end_with?(".#{site}") }&.last || host
  end

  def url_is_a_web_address
    return if url.match?(%r{\Ahttps?://[^\s/]+\.\S+\z}i)

    errors.add(:base, "That link doesn't look right. It should be a web address, such as https://patreon.com/example")
  end
end
