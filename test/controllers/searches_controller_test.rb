require "test_helper"

class SearchesControllerTest < ActionDispatch::IntegrationTest
  MODAL = { "Turbo-Frame" => "modal" }.freeze

  setup { sign_in_as users(:one) }

  test "opens from every page, with the shortcut on one link only" do
    get sims_url
    assert_select "a.search-link", 2
    assert_select "a[data-controller=shortcut]", 1

    get search_url, headers: MODAL
    assert_select "dialog input[type=search]"
    assert_select ".dialog-hint", /at least 2 letters/
  end

  test "links to what it finds" do
    sims(:odessa).small_businesses.create!(game_save: game_saves(:one), name: "Silver Thread")

    { "odessa" => sim_path(sims(:odessa)), "silver thread" => sim_path(sims(:odessa)), "willow fen" => household_path(households(:willow_fen)),
      "crick" => save_lot_path(save_lots(:crick_cabana)), "garden society" => club_path(clubs(:garden_society)),
      "hartwell legacy" => dynasty_path(dynasties(:hartwell)), "cheat" => mod_path(mods(:cheat_menu)),
      "willow creek" => world_path(worlds(:willow_creek)) }.each do |words, path|
      get search_url, params: { q: words }, headers: { "Turbo-Frame" => "search-results" }
      assert_select "turbo-frame#search-results a.search-result[href='#{path}']", 1, words
    end
  end

  test "says when nothing matches" do
    get search_url, params: { q: "<b>zzz" }, headers: MODAL
    assert_select "[role=status]", "Nothing matches “<b>zzz”."
  end

  test "offers the full list when there are more than five" do
    6.times { |n| game_saves(:one).sims.create!(first_name: "Pip #{n}") }
    get search_url, params: { q: "pip" }, headers: MODAL
    assert_select ".search-result", 5
    assert_select "a.search-more[href='#{sims_path(q: "pip")}']"
  end

  test "opening its address shows the dashboard" do
    get search_url
    assert_redirected_to root_url
  end
end
