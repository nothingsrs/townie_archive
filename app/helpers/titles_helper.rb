# Page titles. The player's theme decides what the letters look like, so each letter is made by CutoutsHelper
# and styled in looks.css. The label has screen readers say the whole title, not one letter at a time.
module TitlesHelper
  def page_title(text)
    tag.h1 cutout_letters(text), class: "cutout page-title", aria: { label: plain_title(text) }
  end

  # A smaller title inside a page, such as "Members"
  def page_subtitle(text)
    tag.h2 cutout_letters(text), class: "cutout cutout-small", aria: { label: plain_title(text) }
  end
end
