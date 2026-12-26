require "test_helper"

class ModsControllerTest < ActionDispatch::IntegrationTest
  MODAL = { "Turbo-Frame" => "modal" }.freeze

  setup do
    sign_in_as users(:one)
    @save = game_saves(:one)
    @cheats = mods(:cheat_menu)
    @clutter = mods(:clutter)
  end

  test "an entry can say who made it" do
    sign_in_as users(:one)
    patch mod_url(mods(:clutter)), params: { mod: { creator: " Willow  Crafts " } }
    assert_equal "Willow Crafts", mods(:clutter).reload.creator

    get mods_url(q: "willow crafts")
    assert_select "th", /Cottage Clutter Pack\s+By Willow Crafts/
    get mod_url(mods(:clutter))
    assert_select ".record-title p", "By Willow Crafts, from Patreon"
  end

  test "lists and filters the library" do
    get mods_url
    assert_select "tbody th", 2
    assert_select ".stat-note", "1 required in this save"
    assert_select ".chip-pink", "Not installed"

    get mods_url, params: { source: "Patreon" }
    assert_select "tbody th", 1
    get mods_url, params: { source: "none" }
    assert_select ".empty-state strong", "No entries match these filters"
  end

  test "works with an empty library" do
    Mod.destroy_all
    get mods_url
    assert_select ".empty-state strong", "No mods or CC yet"
    get edit_required_mods_url, headers: MODAL
    assert_select ".empty-state strong", "Your library is empty"
  end

  test "shows an entry, and points out what's missing" do
    get mod_url(@clutter)
    assert_select "a[target=_blank][href='https://patreon.com/cottageclutter']"
    assert_select "[role=switch][aria-checked=false]", 1
    assert_select ".size-warning"

    @cheats.update!(url: nil)
    get mod_url(@cheats)
    assert_select ".empty-state strong", "No link"
    assert_select ".size-warning", 0
  end

  test "cannot see or change another player's library" do
    other = mods(:other_player)

    get mod_url(other)
    assert_response :not_found
    patch mod_url(other), params: { mod: { name: "Mine" } }
    assert_response :not_found
    delete mod_url(other)
    assert_response :not_found
    patch required_mods_url, params: { mod_ids: [ other.id ] }
    assert_empty ModRequirement.where(mod: other)
  end

  test "adds an entry that the open save needs" do
    get new_mod_url, headers: MODAL
    assert_select "label", "Required in #{@save.name}"

    post mods_url, params: { mod: { name: "Silver Bun Hair", kind: "cc", category: "CAS", url: "patreon.com/silverbun", required_here: "1" } }
    hair = Mod.find_by!(name: "Silver Bun Hair")
    assert_equal "Patreon", hair.source
    assert hair.required_in?(@save)
  end

  test "keeps the pop-up open when something is wrong" do
    post mods_url, headers: MODAL, params: { mod: { name: "", kind: "cc", category: "CAS", url: "nope nope" } }
    assert_response :unprocessable_content
    assert_select "dialog .form-errors li", 2
  end

  test "edits an entry, and the form knows what the save needs" do
    get edit_mod_url(@clutter), headers: MODAL
    assert_select "input[type=checkbox][name='mod[required_here]'][checked]", 1

    patch mod_url(@clutter), params: { mod: { name: "Clutter", required_here: "0" } }
    assert_equal "Clutter", @clutter.reload.name
    assert_not @clutter.required_in?(@save)
  end

  test "each switch changes one thing" do
    patch mod_url(@clutter), params: { mod: { installed: "true" } }
    assert @clutter.reload.installed?
    assert @clutter.required_in?(@save)

    patch mod_url(@clutter), params: { mod: { required_here: "false" } }
    assert @clutter.reload.installed?
    assert_not @clutter.required_in?(@save)
  end

  test "chooses everything the save needs in one go" do
    second = users(:one).game_saves.create!(name: "Second save")
    @clutter.require_in(second, true)

    get edit_required_mods_url, headers: MODAL
    assert_select "input[type=checkbox][checked]", 1

    patch required_mods_url, params: { mod_ids: [ @cheats.id ] }
    assert_redirected_to mods_url
    assert_equal [ @cheats ], Mod.required_in(@save).to_a
    assert_equal [ @clutter ], Mod.required_in(second).to_a, "other saves keep their own list"

    patch required_mods_url
    assert_empty Mod.required_in(@save)
  end

  test "asks before deleting, then deletes" do
    get confirm_destroy_mod_url(@cheats), headers: MODAL
    assert_select "dialog h2", "Delete Overhauled Cheat Menu?"

    assert_difference("Mod.count", -1) { delete mod_url(@cheats) }
    assert_redirected_to mods_url
  end
end
