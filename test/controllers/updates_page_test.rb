require "test_helper"

class UpdatesPageTest < ActionDispatch::IntegrationTest
  test "anyone can read the updates" do
    get updates_url
    assert_response :success
    assert_select "h1", "Updates"
    assert_select "section#next li", 4
    assert_select "section#new article", minimum: 1
  end

  test "the footer links to it" do
    get help_url
    assert_select ".footer-links a[href='#{updates_path}']", "Updates"
  end

  test "it has a Ko-fi button once there's a link" do
    get updates_url
    has_link = Site.const_defined?(:KOFI_URL) && Site::KOFI_URL.present?
    assert_select "a.kofi-button[href=?]", Site::KOFI_URL if has_link
    assert_select "a.kofi-button", 0 unless has_link
  end
end
