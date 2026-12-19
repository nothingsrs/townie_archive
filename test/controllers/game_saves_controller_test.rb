require "test_helper"

class GameSavesControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in_as users(:one) }

  test "lists your own saves only" do
    get game_saves_url
    assert_response :success
    assert_select "strong", "Oakmere Legacy"
    assert_select "strong", text: "Another save", count: 0
  end

  test "creates a save and opens it" do
    post game_saves_url, params: { game_save: { name: "Legacy run", starting_season: "fall", notes: "" } }
    assert_redirected_to root_url
    assert_equal "Legacy run", users(:one).reload.open_save.name
  end

  test "edits a save" do
    patch game_save_url(game_saves(:one)), params: { game_save: { name: "Renamed" } }
    assert_equal "Renamed", game_saves(:one).reload.name
  end

  test "switches saves" do
    other = users(:one).game_saves.create!(name: "Second save")
    patch switch_game_save_url(other)
    assert_equal other, users(:one).reload.open_save
  end

  test "cannot open another player's save" do
    patch switch_game_save_url(game_saves(:two))
    assert_response :not_found
  end

  test "shows the form in a pop-up" do
    get new_game_save_url, headers: { "Turbo-Frame" => "modal" }
    assert_response :success
    assert_select "turbo-frame#modal dialog"
  end

  test "keeps the pop-up open when the name is missing" do
    post game_saves_url, params: { game_save: { name: "" } }, headers: { "Turbo-Frame" => "modal" }
    assert_response :unprocessable_content
    assert_select "dialog .form-errors"
  end

  test "moves the whole page after saving from a pop-up" do
    post game_saves_url, params: { game_save: { name: "Pop-up save" } }, as: :turbo_stream
    assert_response :success
    assert_select "turbo-stream[action=redirect][target='#{root_path}']"
  end
end
