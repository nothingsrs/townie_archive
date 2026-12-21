require "test_helper"

class ModBatchesControllerTest < ActionDispatch::IntegrationTest
  MODAL = { "Turbo-Frame" => "modal" }.freeze

  setup do
    sign_in_as users(:one)
    @save = game_saves(:one)
    @odessa = sims(:odessa)
  end

  test "opens with every Sim, household and lot to choose from" do
    get new_mod_batch_url(attach_to: "sim-#{@odessa.id}"), headers: MODAL
    assert_select "optgroup", 3
    assert_select "option[selected]", "Odessa Hartwell"
  end

  test "reviews links, skipping repeats and lines that aren't links" do
    assert_no_difference("Mod.count") do
      post review_mod_batch_url, headers: MODAL, params: { installed: "1", links: <<~LINKS }
        https://curseforge.com/sims4/extra-aspirations

        patreon.com/silver-bun
        patreon.com/silver-bun
        https://patreon.com/cottageclutter
        just some words
      LINKS
    end

    assert_response :success
    assert_select ".batch-row", 2
    assert_select "input[name='mods[][name]'][value='Extra Aspirations']"
    assert_select "input[name='mods[][url]'][value='https://patreon.com/silver-bun']"
    assert_select "input[name=installed][value='1']"
    assert_select ".size-warning", 2
  end

  test "asks again when there's nothing to add" do
    [ "", "https://patreon.com/cottageclutter" ].each do |links|
      post review_mod_batch_url, headers: MODAL, params: { links: links }
      assert_response :unprocessable_content
      assert_select "dialog .form-errors"
    end
  end

  test "takes fifty links at a time" do
    links = Array.new(52) { |n| "https://example.com/thing-#{n}-set" }.join("\n")
    post review_mod_batch_url, headers: MODAL, params: { links: links }
    assert_select ".batch-row", 50
    assert_select ".size-warning", /last 2 lines/
  end

  test "adds them all with the same options" do
    post mod_batch_url, params: { attach_to: "sim-#{@odessa.id}", installed: "1", required: "1", mods: [
      { name: "Silver Bun", kind: "cc", category: "CAS", url: "https://patreon.com/silver-bun" },
      { name: "Extra Aspirations", kind: "mod", category: "Gameplay", url: "https://curseforge.com/sims4/extra" } ] }
    assert_redirected_to sim_url(@odessa)

    added = ModAttachment.of(@odessa).map(&:mod)
    assert_equal [ "Extra Aspirations", "Silver Bun" ], added.map(&:name).sort
    assert added.all? { |mod| mod.installed? && mod.required_in?(@save) && mod.user == users(:one) }
  end

  test "saves nothing until every entry is right" do
    assert_no_difference("Mod.count") do
      post mod_batch_url, headers: MODAL, params: { mods: [
        { name: "Silver Bun", kind: "cc", category: "CAS", url: "https://patreon.com/silver-bun" },
        { name: "", kind: "cc", category: "CAS", url: "https://patreon.com/other" } ] }
    end
    assert_response :unprocessable_content
    assert_select ".batch-row", 2
    assert_select ".batch-row [role=alert]", 1
  end

  test "cannot attach to another player's Sim" do
    post mod_batch_url, params: { attach_to: "sim-#{sims(:other_player).id}", mods: [ { name: "X", kind: "cc", category: "CAS", url: "" } ] }
    assert_response :not_found
  end
end
