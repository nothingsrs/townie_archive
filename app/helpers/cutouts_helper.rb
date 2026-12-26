# Titles in letters cut from magazines, for Sims' and households' pages. Other pages use TitlesHelper. Each letter's colour, font and tilt come from its place in the
# title, so a title always looks the same. The classes are in cutouts.css.
module CutoutsHelper
  COLOURS = 6
  FONTS = 8
  TILTS = 7

  # The page's main heading: <%= cutout_heading @sim.name %>
  # The label has screen readers say the whole title, not one letter at a time.
  def cutout_heading(text)
    tag.h1 cutout_letters(text), class: "cutout", aria: { label: plain_title(text) }
  end

  def cutout_letters(text)
    title = plain_title(text)
    letters = title.delete(" ").grapheme_clusters.size
    place = -1

    words = title.split.map do |word|
      tag.span(safe_join(word.grapheme_clusters.map { |letter| cutout_letter(letter, place += 1, letters) }), class: "cutout-word")
    end
    safe_join(words, " ")
  end

  private

  def cutout_letter(letter, place, letters)
    colour = (place * 3 + place / 2) % COLOURS
    font = (place * 5 + letters) % FONTS
    tag.span letter, class: "cut cut-colour-#{colour} cut-font-#{font} cut-tilt-#{(place * 3 + letters) % TILTS}"
  end

  # content_for gives back text that's already escaped, so "&amp;" becomes "&" before it's split into letters
  def plain_title(text)
    text.html_safe? ? CGI.unescapeHTML(text.to_str) : text.to_s
  end
end
