module DashboardHelper
  AGE_COLORS = %w[pink yellow rose purple teal green blue].freeze
  LIFE_STATE_COLORS = %w[green teal purple blue pink yellow rose].freeze

  DASHBOARD_SECTIONS = {
    "totals" => "Totals", "population" => "Population", "households" => "Households",
    "dynasties-clubs" => "Dynasties & clubs", "sims" => "Sims", "worlds-lots" => "Worlds & lots"
  }.freeze

  # Tells the CSS how long a number is, so it can shrink to stay on one line. See "Numbers that fit" in paper.css.
  def fit_to(value) = "--chars: #{value.to_s.length}"

  # A number on a scrap of cut paper. Put them in a <dl class="scraps">.
  # paper is pink, yellow, sky, mint, light-pink or lilac.
  def scrap(label, value, paper:, note:, path: nil)
    number = path ? link_to(value, path, class: "stat-link", aria: { label: "#{label}: #{value}. View" }) : value

    tag.div class: "stat scrap paper-#{paper}", style: fit_to(value) do
      safe_join([ tag.dt(label), tag.dd(number), tag.dd(note, class: "stat-note") ])
    end
  end

  # "76%", or "<1%" so small groups never look empty
  def share(count, total)
    return "0%" if count.zero? || total.zero?

    percent = (count * 100.0 / total).round
    percent.zero? ? "<1%" : "#{percent}%"
  end

  # A list's rows as a bar list shows them: [ label, bar size, text on the right ]
  def bar_rows(key, rows)
    case key
    when "builds" then rows.map { |world, done, total| [ world, done.fdiv(total), "#{done} of #{total}" ] }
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
