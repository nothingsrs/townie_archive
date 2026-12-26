# For records that can have a photo on their page
module HasPhoto
  extend ActiveSupport::Concern

  included do
    has_one :photo, as: :record, dependent: :destroy
    scope :with_photos, -> { includes(Photo::SMALL) }
  end
end
