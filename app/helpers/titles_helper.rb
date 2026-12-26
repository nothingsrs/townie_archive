# Page titles with a highlighter line under them. The styles are in titles.css.
# Sims' and households' pages use CutoutsHelper instead, because their title letters can change.
module TitlesHelper
  def page_title(text)
    tag.h1 tag.span(text), class: "page-title"
  end

  # A smaller title inside a page, such as "Members"
  def page_subtitle(text)
    tag.h2 tag.span(text), class: "page-title page-title-small"
  end
end
