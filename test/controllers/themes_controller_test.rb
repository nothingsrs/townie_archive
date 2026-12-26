require "test_helper"

class ThemesControllerTest < ActionDispatch::IntegrationTest
  setup { sign_in_as users(:one) }

  test "remembers the theme, even after signing out" do
    patch theme_url, params: { theme: "dark" }
    assert_response :no_content

    get account_url
    assert_select "html[data-theme=dark]", 1
    assert_select "input[name=theme][value=dark][checked]", 1

    delete session_url
    get new_session_url
    assert_select "html[data-theme=dark]", 1
  end

  test "System goes back to following the device, and so does anything we don't know" do
    %w[system purple].each do |theme|
      patch theme_url, params: { theme: "light" }
      patch theme_url, params: { theme: theme }
      get account_url
      assert_select "html[data-theme=system]", 1
      assert_select "input[name=theme][value=system][checked]", 1
    end
  end

  test "the sidebar has a button for each mode" do
    get root_url
    assert_select ".appearance-card button[name=theme]", 2
  end
end
