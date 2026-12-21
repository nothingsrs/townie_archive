require "test_helper"

class SearchTest < ActiveSupport::TestCase
  setup { @save = game_saves(:one) }

  test "finds names across the save, the library and the worlds" do
    sims(:odessa).small_businesses.create!(game_save: @save, name: "Hartwell & Daughters")
    users(:one).mods.create!(name: "Hartwell Manor", kind: "file", category: "Lot build tray file")

    assert_equal %i[sims dynasties small_businesses mods], kinds("hartwell")
    assert_equal %i[lots], kinds("crick")
    assert_equal %i[households worlds], kinds("willow")
    assert_equal %i[clubs], kinds("garden soc")
  end

  test "finds a Sim by their full name, however it's typed" do
    assert_equal [ sims(:odessa) ], search("  ODESSA   hart ").groups.first.records
  end

  test "leaves out other players and other saves" do
    assert_empty kinds("another player")
    assert_empty Search.new(users(:one).game_saves.create!(name: "Second save"), "odessa").groups
  end

  test "waits for two letters, and treats symbols as ordinary text" do
    assert_empty kinds("o")
    assert_empty kinds("%%")
    assert_empty kinds(nil)
    assert_empty kinds("' OR 1=1 --")
  end

  test "names that start with the words come first, five at most" do
    %w[Zed Yara Xan].each { |name| @save.sims.create!(first_name: name, last_name: "Mirabel") }
    group = search("mira").groups.first
    assert_equal [ "Mira", "Xan Mirabel", "Yara Mirabel", "Zed Mirabel" ], group.records.map(&:name)
    assert_not group.more

    2.times { |n| @save.sims.create!(first_name: "Mira #{n}") }
    group = search("mira").groups.first
    assert_equal 5, group.records.size
    assert group.more
  end

  private

  def search(words) = Search.new(@save, words)
  def kinds(words) = search(words).groups.map(&:kind)
end
