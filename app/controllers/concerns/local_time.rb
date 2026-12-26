# Shows dates in the visitor's own time zone. Their browser says which one it is, in a cookie set by application.js.
module LocalTime
  extend ActiveSupport::Concern

  FALLBACK = "America/Vancouver" # only until the browser has said, on somebody's very first page

  included do
    around_action :use_their_time_zone
  end

  private

  def use_their_time_zone(&page)
    Time.use_zone(ActiveSupport::TimeZone[cookies[:time_zone].to_s.first(60)] || FALLBACK, &page)
  end
end
