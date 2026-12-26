require "test_helper"

class PageFrameTest < ActionDispatch::IntegrationTest
  setup { sign_in_as users(:one) }

  test "every signed-in page has the banner, the menu and one Add entry menu" do
    [ root_url, clubs_url, game_saves_url ].each do |address|
      get address
      assert_response :success
      assert_select "a.site-banner[href='#{root_path}'] img", 1
      assert_select ".side-menu .nav-link", 7
      assert_select "#add-menu a[href='#{new_sim_path}']", 1
      assert_select "h1.cutout[aria-label]", 1
    end
  end

  test "highlights the page you're on, and pages inside it" do
    get clubs_url
    assert_select ".nav-link[aria-current=page]", "Clubs"

    get club_url(clubs(:garden_society))
    assert_select ".nav-link[aria-current=true]", "Clubs"
  end

  test "the message after saving clears itself" do
    patch account_url, params: { user: { name: "Juniper" } }
    follow_redirect!
    assert_select ".form-notice[role=status][data-controller=notice]", 1
  end

  test "the information pages have the banner too" do
    get help_url
    assert_select "a.site-banner", 1
  end
end
