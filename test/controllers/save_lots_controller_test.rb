require "test_helper"

class SaveLotsControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in_as users(:one) }

  test "changes a build status and updates the totals" do
    lot = save_lots(:crick_cabana)
    patch save_lot_url(lot), params: { save_lot: { build_status: "completed" } }, as: :turbo_stream

    assert_response :success
    assert lot.reload.completed?
    assert_select "turbo-stream[target=world-stats]"
  end

  test "cannot change another player's lot" do
    game_saves(:two).add_missing_lots
    lot = game_saves(:two).save_lots.first
    patch save_lot_url(lot), params: { save_lot: { build_status: "completed" } }

    assert_response :not_found
  end

  test "cannot change a locked lot" do
    patch save_lot_url(save_lots(:studio)), params: { save_lot: { build_status: "completed" } }

    assert_redirected_to world_url(worlds(:del_sol_valley))
    assert save_lots(:studio).reload.not_started?
  end
end
