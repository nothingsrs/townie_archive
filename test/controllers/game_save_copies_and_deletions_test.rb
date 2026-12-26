require "test_helper"

class GameSaveCopiesAndDeletionsTest < ActionDispatch::IntegrationTest
  MODAL = { "Turbo-Frame" => "modal" }.freeze

  setup do
    @user = users(:one)
    @save = game_saves(:one)
    sign_in_as @user
  end

  test "duplicates a save and opens the copy" do
    get new_game_save_copy_url(@save), headers: MODAL
    assert_select "input[name=name][value='Copy of Oakmere Legacy']"
    assert_select ".copy-parts input[checked]", 6

    post game_save_copy_url(@save), params: { name: "What if", parts: %w[sims households] }
    assert_redirected_to root_url
    copy = @user.reload.open_save
    assert_equal [ "What if", 2, 0 ], [ copy.name, copy.sims.count, copy.clubs.count ]

    get root_url
    assert_response :success
  end

  test "keeps the pop-up open, and the choices, when the name is missing" do
    post game_save_copy_url(@save), headers: MODAL, params: { name: "", parts: %w[sims] }
    assert_response :unprocessable_content
    assert_select "dialog .form-errors"
    assert_select ".copy-parts input[checked]", 1
  end

  test "the only save cannot be deleted" do
    get new_game_save_deletion_url(@save), headers: MODAL
    assert_select "dialog p", /your only save/

    assert_no_difference("GameSave.count") { post game_save_deletion_url(@save), params: { confirmation: "DELETE" } }
    assert_response :unprocessable_content
  end

  test "deletes the open save after typing DELETE, then opens another" do
    second = @user.game_saves.create!(name: "Second save")
    @user.update!(current_game_save: @save)

    get edit_game_save_url(@save), headers: MODAL
    assert_select "a", "Delete save"
    get new_game_save_deletion_url(@save), headers: MODAL
    assert_select "dialog p", /2 Sims, 2 households, 1 club, and 1 dynasty/

    assert_no_difference("GameSave.count") { post game_save_deletion_url(@save), headers: MODAL, params: { confirmation: "delete" } }
    assert_select "dialog .form-errors"

    post game_save_deletion_url(@save), params: { confirmation: "DELETE" }
    assert_redirected_to game_saves_url
    assert_not GameSave.exists?(@save.id)
    assert_equal second, @user.reload.open_save
    assert_equal 2, @user.mods.count
    follow_redirect!
    assert_response :success
  end

  test "cannot copy or delete another player's save" do
    post game_save_copy_url(game_saves(:two)), params: { name: "Mine" }
    assert_response :not_found
    post game_save_deletion_url(game_saves(:two)), params: { confirmation: "DELETE" }
    assert_response :not_found
  end
end
