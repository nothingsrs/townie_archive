module StatsHelper
  # A number with a label above it and a note below. Give it a path to make the whole card clickable.
  def stat_card(label, value, color:, note: nil, path: nil)
    number = path ? link_to(value, path, class: "stat-link", aria: { label: "#{label}: #{value}. View" }) : value

    tag.div class: [ "stat", ("stat-clickable" if path) ].compact.join(" ") do
      safe_join([
        tag.dt(safe_join([ tag.i(nil, style: "background: var(--accent-#{color})"), label ])),
        tag.dd(number),
        (tag.dd(note, class: "stat-note") if note)
      ].compact)
    end
  end
end
