# How the website looks to one player: its colors, background and title letters
module SiteLook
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
end
