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

  test "Edit only changes the name, and each card has a pop-up of its own" do
    get edit_mod_url(@clutter), headers: MODAL
    assert_equal [ "mod[name]" ], css_select("dialog [name^='mod[']").map { |field| field["name"] }

    fields = { "basics" => %w[creator kind category], "link" => %w[url], "notes" => %w[notes] }
    get mod_url(@clutter)
    links = css_select("a[data-turbo-frame=modal]").map { |link| link["href"] }
    fields.each do |section, names|
      assert_includes links, edit_mod_section_path(@clutter, section)
      get edit_mod_section_url(@clutter, section), headers: MODAL
      assert_equal names.map { |name| "mod[#{name}]" }, css_select("dialog [name^='mod[']").map { |field| field["name"] }
    end
  end

  test "changes one card at a time" do
    patch mod_section_url(@clutter, "basics"), params: { mod: { creator: "Willow Crafts", kind: "cc", category: "CAS", name: "Ignored" } }
    assert_redirected_to mod_url(@clutter)
    assert_equal [ "Willow Crafts", "CAS" ], [ @clutter.reload.creator, @clutter.category ]
    assert_not_equal "Ignored", @clutter.name

    patch mod_section_url(@clutter, "link"), headers: MODAL, params: { mod: { url: "nope nope" } }
    assert_response :unprocessable_content
    assert_select "dialog h2", "Change link"

    get edit_mod_section_url(@clutter, "everything"), headers: MODAL
    assert_response :not_found
    other = users(:two).mods.create!(name: "Not yours", kind: "cc", category: "CAS")
    patch mod_section_url(other, "notes"), params: { mod: { notes: "Mine" } }
    assert_response :not_found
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
