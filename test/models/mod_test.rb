require "test_helper"

class ModTest < ActiveSupport::TestCase
  setup do
    @user = users(:one)
    @save = game_saves(:one)
    @cheats = mods(:cheat_menu)
    @clutter = mods(:clutter)
  end

  test "the source comes from the link" do
    { "https://www.patreon.com/posts/1" => "Patreon", "https://legacy.curseforge.com/sims4" => "CurseForge",
      "https://drive.google.com/file/d/1" => "Google Drive", "https://www.dropbox.com/s/1" => "Dropbox",
      "https://www.ea.com/games/the-sims/the-sims-4/pc/gallery/1" => "Sims 4 Gallery",
      "https://modthesims.info/d/1" => "modthesims.info", "https://notpatreon.com/x" => "notpatreon.com" }.each do |url, source|
      @cheats.update!(url: url)
      assert_equal source, @cheats.source
    end
  end

  test "links are optional, and https:// is added when it's missing" do
    @cheats.update!(url: " ")
    assert_equal [ nil, nil ], [ @cheats.url, @cheats.source ]

    @cheats.update!(url: "patreon.com/softskin")
    assert_equal "https://patreon.com/softskin", @cheats.url
  end

  test "only web addresses are allowed as links" do
    [ "javascript:alert(1)", "file:///Users/me/mods", "https://nowhere", "two words" ].each do |url|
      assert_not @cheats.update(url: url), url
    end
  end

  test "the type and category come from the lists" do
    assert_not @cheats.update(kind: "spell")
    assert_not @cheats.update(category: "Hair")
    assert @cheats.update(kind: "mod", category: "Other")
  end

  test "each save has its own requirements" do
    second = @user.game_saves.create!(name: "Second save")
    @cheats.require_in(second, true)
    @cheats.require_in(second, true)

    assert @cheats.required_in?(second)
    assert_not @cheats.required_in?(@save)
    assert_equal [ @clutter ], Mod.required_in(@save).to_a

    @cheats.require_in(second, false)
    assert_not @cheats.required_in?(second)
  end

  test "cannot be required in another player's save" do
    assert_not ModRequirement.new(mod: @cheats, game_save: game_saves(:two)).valid?
  end

  test "filters" do
    { q: "curse", kind: "mod", category: "Utility", source: "CurseForge", status: "installed", importance: "optional" }.each do |filter, value|
      assert_equal [ @cheats ], @user.mods.matching({ filter => value }, @save).to_a, filter
    end
    { status: "missing", importance: "required" }.each do |filter, value|
      assert_equal [ @clutter ], @user.mods.matching({ filter => value }, @save).to_a, filter
    end
    assert_empty @user.mods.matching({ source: "none" }, @save)
  end

  test "deleting a save keeps the library" do
    assert_difference("ModRequirement.count", -1) do
      assert_no_difference("Mod.count") { @save.destroy! }
    end
  end
end
