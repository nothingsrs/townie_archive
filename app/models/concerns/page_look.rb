# How a Sim's or household's own page looks. Needs the look_colors, look_background and look_letters columns.
module PageLook
  extend ActiveSupport::Concern

  # The first choice of each part is the standard one, and the CSS is in looks.css
  LOOKS = {
    look_colors: { "standard" => "Standard", "grape" => "Grape", "cherry" => "Cherry", "forest" => "Forest",
                   "ocean" => "Ocean", "sunset" => "Sunset", "midnight" => "Midnight", "cocoa" => "Cocoa" },
    look_background: { "dots" => "Dots", "checks" => "Checks", "stripes" => "Stripes", "stars" => "Stars",
                       "hearts" => "Hearts", "diamonds" => "Diamonds", "bricks" => "Bricks", "plain" => "Plain" },
    look_letters: { "highlighter" => "Highlighter", "cutout" => "Cut-out", "typewriter" => "Typewriter",
                    "bubble" => "Bubble", "handwritten" => "Handwritten" }
  }.freeze

  included do
    LOOKS.each { |part, choices| validates part, inclusion: { in: choices.keys } }
  end

  class_methods do
    # Reads a summary back from an export. Anything it doesn't know stays standard.
    def look_from(summary)
      names = summary.to_s.split(",").map { |name| Import.simplify(name) }
      LOOKS.transform_values { |choices| choices.keys.find { |key| Import.simplify(choices[key]).in?(names) } }.compact
    end
  end

  # "Grape, Stars, Bubble" for exports, or nothing for the standard look
  def look_summary
    names = LOOKS.map { |part, choices| choices[self[part]] }
    names.join(", ") unless names == LOOKS.values.map { |choices| choices.values.first }
  end
end
