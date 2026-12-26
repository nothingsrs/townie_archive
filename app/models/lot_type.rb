class LotType < ApplicationRecord
  RENTAL = "Residential Rental"
  APARTMENT = "Apartment"
  BUSINESSES = [ "Restaurant", "Retail", "Vet Clinic" ].freeze
  HOME_BUSINESS = "Small Business Residential"
  NO_HOME_BUSINESS = [ RENTAL, "University Housing" ].freeze # the game doesn't allow one here
  VENUE = "Small Business Venue" # belongs to the Sim who runs the business there

  # Types one household can live on. Rentals hold a household in each unit instead.
  scope :homes, -> { where(residential: true).where.not(name: RENTAL) }

  validates :name, :category, presence: true

  def rental?
    name == RENTAL
  end

  def apartment?
    name == APARTMENT
  end

  # Types a household can own without living there
  def ownable?
    rental? || BUSINESSES.include?(name)
  end

  def venue?
    name == VENUE
  end

  def allows_home_business?
    NO_HOME_BUSINESS.exclude?(name)
  end

  def home?
    residential? && !rental?
  end
end
