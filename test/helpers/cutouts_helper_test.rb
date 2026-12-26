require "test_helper"

class CutoutsHelperTest < ActionView::TestCase
  include TitlesHelper

  test "each letter gets its own scrap, and screen readers get the whole title" do
    heading = Nokogiri::HTML5.fragment(page_title("Pip Fen"))

    assert_equal "Pip Fen", heading.at("h1")["aria-label"]
    assert_equal "Pip Fen", heading.text
    assert_equal 2, heading.css(".cutout-word").size
    assert_equal 6, heading.css(".cut").size
  end

  test "keeps symbols whole, whether or not the title is already escaped" do
    [ "Mods & CC", "Mods &amp; CC".html_safe ].each do |title|
      heading = Nokogiri::HTML5.fragment(page_title(title))
      assert_equal "Mods & CC", heading.text
      assert_equal "Mods & CC", heading.at("h1")["aria-label"]
    end
  end

  test "never lets a title add its own HTML" do
    assert_no_match "<b>", page_title("<b>Pip</b>")
  end

  test "a title looks the same every time" do
    assert_equal page_title("Clubs"), page_title("Clubs")
  end
end
