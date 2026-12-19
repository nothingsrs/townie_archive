require "test_helper"

class HomeControllerTest < ActionDispatch::IntegrationTest
  test "sends visitors to sign in" do
    get root_url
    assert_redirected_to new_session_url
  end

  test "shows home when signed in" do
    sign_in_as users(:one)
    get root_url
    assert_response :success
  end
end