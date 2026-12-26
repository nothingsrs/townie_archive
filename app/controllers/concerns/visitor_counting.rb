# Counts visits to the landing page. Your number is only kept in your own session cookie, so refreshing doesn't count twice.
module VisitorCounting
  BOTS = /bot|crawl|spider|slurp|preview|monitor|facebookexternalhit|curl|wget|headless/i

  extend ActiveSupport::Concern

  private

  def count_visit
    return if session[:visitor_number] || !request.get? || request.user_agent.blank? || request.user_agent.match?(BOTS)

    session[:visitor_number] = VisitorCount.add
  end
end
