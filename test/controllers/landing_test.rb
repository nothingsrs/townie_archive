require "test_helper"

class LandingTest < ActionDispatch::IntegrationTest
  test "signed-out visitors get the landing page, with what search engines and link previews read" do
    get root_url
    assert_response :success
    assert_select "h1", /Your save has a lot going on/
    assert_select "a[href='#{new_registration_path}']", /Start/
    assert_select "a[href='#{new_session_path}']", "Sign in"
    assert_select "meta[name=description][content*='Sims 4']"
    assert_select "link[rel=canonical][href='#{root_url}']"
    assert_select "meta[property='og:title']"
    assert_select "script[type='application/ld+json']", /WebApplication/
    assert_select ".app-shell", 0 # no sidebar
  end

  test "signed-in players still get their dashboard" do
    sign_in_as users(:one)
    get root_url
    assert_response :success
    assert_select "h1", { text: /Your save has a lot going on/, count: 0 }
  end

  test "the Ko-fi button only shows once there's a link" do
    get root_url
    assert_select "a", { text: "Support on Ko-fi", count: Site.const_defined?(:KOFI_URL) && Site::KOFI_URL.present? ? 1 : 0 }
  end
end
