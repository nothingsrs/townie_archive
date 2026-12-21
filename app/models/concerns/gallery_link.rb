# For records with an optional link to the Sims 4 Gallery.
module GalleryLink
  extend ActiveSupport::Concern

  included do
    normalizes :gallery_url, with: ->(url) { url.strip.presence }
    validate :gallery_url_is_a_web_address, if: :gallery_url
  end

  private

  def gallery_url_is_a_web_address
    return if gallery_url.match?(%r{\Ahttps?://\S+\z}i)

    errors.add(:base, "Gallery link must start with https://")
  end
end
