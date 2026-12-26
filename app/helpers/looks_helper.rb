# "Change this page's look" on Sims' and households' pages
module LooksHelper
  # What's behind the page, and what the picker shows: data-colors, data-background and data-letters for looks.css
  def look_data(record)
    { colors: record.look_colors, background: record.look_background, letters: record.look_letters }
  end

  # "Odessa" for a Sim, or a household's whole name
  def short_name(record)
    record.is_a?(Sim) ? record.first_name : record.name
  end
end
