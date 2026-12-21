module DashboardHelper
  AGE_COLORS = %w[pink yellow orange purple blue teal green].freeze
  LIFE_STATE_COLORS = %w[green teal purple pink yellow orange blue].freeze

  DASHBOARD_SECTIONS = {
    "totals" => "Totals", "population" => "Population", "households" => "Households",
    "dynasties-clubs" => "Dynasties & clubs", "sims" => "Sims", "worlds-lots" => "Worlds & lots"
  }.freeze

  # "76%", or "<1%" so small groups never look empty
  def share(count, total)
    return "0%" if count.zero? || total.zero?

    percent = (count * 100.0 / total).round
    percent.zero? ? "<1%" : "#{percent}%"
  end

  # Bar width as a CSS percentage
  def bar_width(value, largest)
    largest.to_i.zero? ? "0%" : "#{(value * 100.0 / largest).round(1)}%"
  end
end
