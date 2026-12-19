require "test_helper"

class WorldsControllerTest < ActionDispatch::IntegrationTest
  test "visitors have to sign in" do
    get worlds_url
    assert_redirected_to new_session_url
  end

  test "lists worlds under their type of pack" do
    sign_in_as users(:one)
    get worlds_url
    assert_response :success
    assert_select "#base-game h3", "Willow Creek"
    assert_select "#expansion h3", "Del Sol Valley"
  end

  test "shows the lots from the open save" do
    save_lots(:crick_cabana).update!(name: "Fen Cottage")
    sign_in_as users(:one)
    get world_url(worlds(:willow_creek))
    assert_response :success
    assert_select "#foundry-cove th", "Fen Cottage"
  end
end
