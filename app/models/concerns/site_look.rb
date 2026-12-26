# How the website looks to one player: its colors, background and title letters
module SiteLook
  extend ActiveSupport::Concern

  # The first choice of each part is the standard one, and the CSS is in looks.css
  LOOKS = {
    look_colors: { "standard" => "Standard", "grape" => "Grape", "cherry" => "Cherry", "forest" => "Forest",
                   "ocean" => "Ocean", "sunset" => "Sunset", "midnight" => "Midnight", "cocoa" => "Cocoa",
                   "newsprint" => "Newsprint", "cyberpunk" => "Cyberpunk", "periwinkle" => "Periwinkle", "bubblegum" => "Bubblegum" },
    look_background: { "dots" => "Dots", "checks" => "Checks", "stripes" => "Stripes", "stars" => "Stars",
                       "hearts" => "Hearts", "diamonds" => "Diamonds", "bricks" => "Bricks", "plain" => "Plain",
                       "grid" => "Grid", "zigzag" => "Zigzag", "clouds" => "Clouds", "flowers" => "Flowers" },
    look_letters: { "highlighter" => "Highlighter", "cutout" => "Cut-out", "typewriter" => "Typewriter",
                    "bubble" => "Bubble", "handwritten" => "Handwritten", "neon" => "Neon", "label" => "Label maker",
                    "pixel" => "Pixel", "3d" => "3D" }
  }.freeze

  included do
    LOOKS.each { |part, choices| validates part, inclusion: { in: choices.keys } }
  end
end
