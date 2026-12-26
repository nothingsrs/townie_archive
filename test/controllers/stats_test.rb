require "test_helper"

class StatsTest < ActionDispatch::IntegrationTest
  test "players can't see it" do
    sign_in_as users(:one)
    get stats_url
    assert_response :not_found
  end

  test "visitors can't see it" do
    get stats_url
    assert_response :redirect
  end

  test "admins see the numbers, without themselves" do
    admin = users(:one)
    admin.update!(admin: true)
    sign_in_as admin
    get stats_url
    assert_response :success
    assert_select "h2", "Players"
    assert_select ".stats-row", text: /Accounts\s*#{User.where(admin: false).count}/
    assert_select ".stats-row", 8 + 4 + 5 + 7
  end
end
