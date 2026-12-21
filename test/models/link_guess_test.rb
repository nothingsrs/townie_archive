require "test_helper"

class LinkGuessTest < ActiveSupport::TestCase
  test "finds a name in the link" do
    { "https://curseforge.com/sims4/mods/better-build-search" => "Better Build Search",
      "https://www.patreon.com/posts/cottage-clutter-pack-1234567" => "Cottage Clutter Pack",
      "https://dropbox.com/s/ab12/Willow%20Fen.package?dl=0" => "Willow Fen",
      "https://example.com/grandma's-hair/" => "Grandma's Hair",
      "https://patreon.com/softskin" => "Softskin" }.each do |url, name|
      assert_equal name, LinkGuess.new(url).name
    end
  end

  test "leaves the name empty when nothing reads like one" do
    [ "https://drive.google.com/file/d/1AbC9xYz0QwErTy7UiOp/view", "https://patreon.com", "https://example.com/%zz", nil ].each do |url|
      assert_equal "", LinkGuess.new(url).name
    end
  end

  test "guesses the type from the website" do
    { "https://curseforge.com/a" => "mod", "https://drive.google.com/a" => "file", "https://patreon.com/a" => "cc" }.each do |url, kind|
      assert_equal kind, LinkGuess.new(url).kind
    end
  end
end
