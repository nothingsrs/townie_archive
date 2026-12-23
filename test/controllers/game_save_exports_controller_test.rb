require "test_helper"

class GameSaveExportsControllerTest < ActionDispatch::IntegrationTest
  setup do
    sign_in_as users(:one)
    @save = game_saves(:one)
  end

  test "downloads the save as a spreadsheet" do
    get game_save_export_url(@save)

    assert_response :success
    assert_equal XlsxFile::TYPE, response.media_type
    assert_match "townie-archive-oakmere-legacy.xlsx", response.headers["Content-Disposition"]
    assert response.body.b.start_with?("PK")
  end

  test "cannot export another player's save" do
    get game_save_export_url(game_saves(:two))
    assert_response :not_found
  end

  test "can be reached from the account page, the list of saves and the delete pop-up" do
    @save.user.game_saves.create!(name: "Second save")

    [ account_url, game_saves_url, new_game_save_deletion_url(@save) ].each do |page|
      get page, headers: page.include?("deletion") ? { "Turbo-Frame" => "modal" } : {}
      assert_select "a[data-turbo=false][href='#{game_save_export_path(@save)}']"
    end
  end
end
