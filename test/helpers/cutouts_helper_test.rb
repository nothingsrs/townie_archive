require "test_helper"

class CutoutsHelperTest < ActionView::TestCase
  test "each letter gets its own scrap, and screen readers get the whole title" do
    heading = Nokogiri::HTML5.fragment(cutout_heading("Pip Fen"))

    assert_equal "Pip Fen", heading.at("h1")["aria-label"]
    assert_equal "Pip Fen", heading.text
    assert_equal 2, heading.css(".cutout-word").size
    assert_equal 6, heading.css(".cut").size
  end

  test "keeps symbols whole, whether or not the title is already escaped" do
    [ "Mods & CC", "Mods &amp; CC".html_safe ].each do |title|
      heading = Nokogiri::HTML5.fragment(cutout_heading(title))
      assert_equal "Mods & CC", heading.text
      assert_equal "Mods & CC", heading.at("h1")["aria-label"]
    end
  end

  test "never lets a title add its own HTML" do
    assert_no_match "<b>", cutout_heading("<b>Pip</b>")
  end

  test "a title looks the same every time" do
    assert_equal cutout_heading("Clubs"), cutout_heading("Clubs")
  end
end
