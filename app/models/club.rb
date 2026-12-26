class Club < ApplicationRecord
  include HasPhoto

  GAME_LIMIT = 8 # Mods can raise this, so going over only shows a warning
  MEMBER_COUNT = "(SELECT COUNT(*) FROM club_memberships WHERE club_memberships.club_id = clubs.id)".freeze

  SIZES = { "small" => "Up to 4 members", "medium" => "5 to 7 members", "large" => "8 or more members" }.freeze
  SORTS = { "name" => "Name, A to Z", "name_desc" => "Name, Z to A",
            "largest" => "Most members", "smallest" => "Fewest members" }.freeze

  belongs_to :game_save
  belongs_to :leader, class_name: "Sim", optional: true
  has_many :club_memberships, dependent: :delete_all
  has_many :sims, through: :club_memberships
  has_many :requirements, -> { order(:created_at, :id) }, class_name: "ClubRequirement", dependent: :delete_all
  has_many :club_activities, dependent: :delete_all
  has_many :activities, through: :club_activities
  belongs_to :hangout_lot, class_name: "SaveLot", optional: true
  belongs_to :hangout_lot_type, class_name: "LotType", optional: true

  enum :joining, { open: "open", invite: "invite" }, prefix: true, validate: true

  normalizes :name, with: ->(name) { name.squish }
  validates :name, presence: true, length: { maximum: 100 }
  validate :leader_is_in_the_same_save, if: -> { leader_id && leader_id_changed? }

  validate :hangout_is_allowed, if: -> { hangout_lot_id_changed? || hangout_lot_type_id_changed? }

  # The leader is always a member
  after_save -> { club_memberships.find_or_create_by!(sim: leader) }, if: :leader

  scope :sorted, ->(sort) {
    by_name = arel_table[:name].lower

    case sort
    when "name_desc" then order(by_name.desc, :id)
    when "largest" then order(Arel.sql("#{MEMBER_COUNT} DESC"), by_name, :id)
    when "smallest" then order(Arel.sql("#{MEMBER_COUNT} ASC"), by_name, :id)
    else order(by_name, :id)
    end
  }

  # Narrows the club list. Blank filters are ignored.
  def self.matching(filters)
    clubs = all
    clubs = clubs.where("clubs.name ILIKE ?", "%#{sanitize_sql_like(filters[:q].squish)}%") if filters[:q].present?
    clubs = clubs.where(joining: filters[:joining]) if filters[:joining].present?

    case filters[:size]
    when "small" then clubs.where("#{MEMBER_COUNT} <= 4")
    when "medium" then clubs.where("#{MEMBER_COUNT} BETWEEN 5 AND 7")
    when "large" then clubs.where("#{MEMBER_COUNT} >= 8")
    else clubs
    end
  end

  # The types this Sim definitely doesn't meet, such as [ "age" ]. Any one value of a type is
  # enough, and anything we can't check is left out.
  def unmet_kinds(sim)
    requirements.group_by(&:kind).select { |_, same_kind| same_kind.all? { |one| one.met_by?(sim) == false } }.keys
  end

  # { save_lot_id => the members living there }
  def member_homes
    sims.by_name.includes(:household).group_by { |sim| sim.household&.save_lot_id }.except(nil)
  end

  # Clubs meet at community lots, or at a member's home.
  def can_meet_at?(save_lot)
    save_lot.lot_type&.residential? == false || member_homes.key?(save_lot.id)
  end

  # True when the hangout was fine once, but isn't anymore. Someone may have moved out.
  def hangout_outdated?
    (hangout_lot.present? && !can_meet_at?(hangout_lot)) || hangout_lot_type&.residential? == true
  end

  # One menu covers both: "lot-12" is a specific lot, "type-5" is any lot of that type.
  def hangout_choice
    if hangout_lot_id
      "lot-#{hangout_lot_id}"
    elsif hangout_lot_type_id
      "type-#{hangout_lot_type_id}"
    end
  end

  def hangout_choice=(choice)
    kind, id = choice.to_s.split("-")
    self.hangout_lot_id = kind == "lot" ? id : nil
    self.hangout_lot_type_id = kind == "type" ? id : nil
  end

  def over_game_limit?
    club_memberships.size > GAME_LIMIT
  end

  # Makes addresses readable: /clubs/2-midnight-bakers
  def to_param
    "#{id}-#{name_in_database.parameterize}"
  end

  private

  def hangout_is_allowed
    lot_allowed = hangout_lot_id.nil? || (hangout_lot&.game_save_id == game_save_id && can_meet_at?(hangout_lot))
    type_allowed = hangout_lot_type_id.nil? || hangout_lot_type&.residential? == false
    return if lot_allowed && type_allowed

    errors.add(:base, "Clubs can only meet at community lots or a member's home")
  end

  def leader_is_in_the_same_save
    errors.add(:base, "That Sim isn't in this save") unless leader&.game_save_id == game_save_id
  end
end
