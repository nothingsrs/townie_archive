# Letters cut from magazines, for titles (see TitlesHelper) and for the initials shown until there's a photo.
# Each letter's colour, font and tilt come from its place, so a title always looks the same. The classes are in cutouts.css.
module CutoutsHelper
  COLOURS = 6
  FONTS = 8
  TILTS = 7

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
