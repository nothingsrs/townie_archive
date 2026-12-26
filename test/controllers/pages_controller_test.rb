require "test_helper"

class PagesControllerTest < ActionDispatch::IntegrationTest
  setup { @pages = { about_url => "About", updates_url => "Updates", help_url => "Help", terms_url => "Terms", privacy_url => "Privacy" } }

  test "anyone can read every page" do
    @pages.each do |address, heading|
      get address
      assert_response :success
      assert_select "h1", heading
      assert_select "a[href='#{new_session_path}']", "Sign in"
      assert_select ".info-tabs a", 5
      assert_select ".info-tabs a[aria-current=page]", heading
      assert_select "#sidebar", 0
    end
  end

  test "signed-in players keep the menu, and one title" do
    sign_in_as users(:one)
    @pages.each_key do |address|
      get address
      assert_response :success
      assert_select ".side-menu .nav-link", 7
      assert_select "h1", 1
      assert_select ".info-tabs a[aria-current=page]", 1
    end
  end

  test "every footer links to the pages, with EA's wording" do
    get new_session_url
    assert_select ".footer-links a", 5
    assert_select ".page-footer p", Site::DISCLAIMER
  end

  test "each link at the top of Help goes to a section" do
    get help_url
    links = css_select(".info-contents a")
    assert_operator links.size, :>, 1
    links.each { |link| assert_select "section#{link["href"]}", 1 }
  end

  test "the import pop-up and sidebar link to Help" do
    sign_in_as users(:one)
    get root_url
    assert_select ".sidebar-nav a[href='#{help_path}']", "Help"

    get new_import_url, headers: { "Turbo-Frame" => "modal" }
    assert_select "a[target=_blank][href='#{help_path(anchor: "import")}']"
  end
end
