require "test_helper"

class WorldsControllerTest < ActionDispatch::IntegrationTest
  test "sums up the save's lots" do
    sign_in_as users(:one)
    save_lots(:crick_cabana).update!(lot_type: lot_types(:rental), build_status: "completed", value: 48_000)
    save_lots(:crick_cabana).units.create!(name: "Unit 1")
    get worlds_url

    assert_select ".stat-note", "of 1 you can build on"
    assert_select ".stat-note", "of 1 unit"
    assert_select ".stat dd", "§48,000"
  end

  test "each lot shows its value, and who lives there" do
    sign_in_as users(:one)
    save_lots(:crick_cabana).update!(value: 48_000)
    get world_url(worlds(:willow_creek))
    assert_select ".lot-value", "§48,000"
    assert_select ".lot-occupancy", "Empty"

    households(:willow_fen).update!(home_choice: "lot-#{save_lots(:crick_cabana).id}")
    get world_url(worlds(:willow_creek))
    assert_select ".lot-occupancy a", "Willow Fen"
    assert_select ".scrap:has(dt:contains('Sims')) dd", "1"
  end

  test "lots that can't be edited don't count towards build progress" do
    sign_in_as users(:one)
    get world_url(worlds(:del_sol_valley))
    assert_select "#world-stats .card-heading span", "0 of 0 lots completed"
  end

  test "visitors have to sign in" do
    get worlds_url
    assert_redirected_to new_session_url
  end

  test "lists worlds under their type of pack" do
    sign_in_as users(:one)
    get worlds_url
    assert_response :success
    assert_select "#base-game h3", "Willow Creek"
    assert_select "#expansion th a", "Del Sol Valley"
  end

  test "shows the lots from the open save" do
    save_lots(:crick_cabana).update!(name: "Fen Cottage")
    sign_in_as users(:one)
    get world_url(worlds(:willow_creek))
    assert_response :success
    assert_select "#foundry-cove th", /Fen Cottage/
  end

  test "shows who lives on each lot" do
    households(:willow_fen).update!(save_lot: save_lots(:crick_cabana))
    sign_in_as users(:one)

    get world_url(worlds(:willow_creek))
    assert_select "#foundry-cove td a", "Willow Fen"
    get worlds_url
    assert_select "#base-game .world-stats div:last-child dd", "1"
  end
end
