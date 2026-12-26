require "test_helper"

class HomeControllerTest < ActionDispatch::IntegrationTest
  test "shows home when signed in" do
    sign_in_as users(:one)
    get root_url
    assert_response :success
  end
end
