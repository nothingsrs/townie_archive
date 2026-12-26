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

  test "has a sign-in form of its own, and the latest updates" do
    get root_url
    assert_select "form[action='#{session_path}'] input[name=password]", 1
    assert_select "form[action='/auth/discord'][method=post] button", "Sign in with Discord"
    assert_select ".whats-new p", LandingHelper::WHATS_NEW.size
  end

  test "the new! sticker comes off after a month" do
    travel_to(LandingHelper::WHATS_NEW.first.first + 5.days) { get root_url }
    assert_select ".new-sticker", 1
    travel_to(LandingHelper::WHATS_NEW.first.first + 40.days) { get root_url }
    assert_select ".new-sticker", 0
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
