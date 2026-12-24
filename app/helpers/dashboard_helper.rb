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

  # A list's rows as a bar list shows them: [ label, bar size, text on the right ]
  def bar_rows(key, rows)
    case key
    when "builds" then rows.map { |world, done, total| [ world, done.fdiv(total), "#{done}/#{total}" ] }
    when "lot-values" then rows.map { |world, value| [ world, value, short_simoleons(value) ] }
    else rows
    end
  end

  # "Show all 9 life states", only when the card leaves some out
  def show_all_link(dashboard, key)
    return unless dashboard.cut_short?(key)

    noun = Dashboard::BREAKDOWNS.fetch(key)[2]
    link_to "Show all #{dashboard.full(key).size} #{noun}", dashboard_breakdown_path(key), class: "text-link show-all-link", data: { turbo_frame: "modal" }
  end

  # Bar width as a CSS percentage
  def bar_width(value, largest)
    largest.to_i.zero? ? "0%" : "#{(value * 100.0 / largest).round(1)}%"
  end
end
