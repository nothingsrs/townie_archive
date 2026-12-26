class ApplicationController < ActionController::Base
  include Authentication
  include LocalTime
  include ActiveStorage::SetCurrent # photo addresses need to know this website's own, in development
  # Only allow modern browsers supporting webp images, web push, badges, import maps, CSS nesting, and CSS :has.
  allow_browser versions: :modern

  # Changes to the importmap will invalidate the etag for HTML responses
  stale_when_importmap_changes
end
