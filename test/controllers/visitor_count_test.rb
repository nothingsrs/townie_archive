require "test_helper"

class VisitorCountTest < ActionDispatch::IntegrationTest
  BROWSER = { "User-Agent" => "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.5 Safari/605.1.15" }.freeze

  test "counts each visitor once, and shows them their number" do
    VisitorCount.create!(id: VisitorCount::ONLY_ROW, visits: 141)

    2.times { get root_url, headers: BROWSER }
    assert_equal 142, VisitorCount.current.visits
    assert_select ".visitors-box .counter", "000142"
    get guestbook_notes_url, headers: BROWSER
    assert_select ".visitor-line", /You are visitor number/

    reset!
    get root_url, headers: BROWSER
    assert_equal 143, VisitorCount.current.visits
  end

  test "starts from nothing" do
    get root_url, headers: BROWSER
    assert_select ".visitors-box .counter", "000001"
  end

  test "leaves out search engines and signed-in players" do
    get root_url, headers: { "User-Agent" => "Mozilla/5.0 (compatible; Googlebot/2.1; +http://www.google.com/bot.html)" }
    assert_response :success
    sign_in_as users(:one)
    get root_url, headers: BROWSER
    assert_equal 0, VisitorCount.current.visits

    get guestbook_notes_url, headers: BROWSER
    assert_select ".visitor-line", /Visitors so far/
  end

  test "both ways into the guestbook are on the landing page and the dashboard" do
    get root_url
    assert_select ".guestbook-strip a[href='#{new_guestbook_note_path}']:not([data-turbo-frame])", "Sign my guestbook"
    assert_select ".guestbook-strip a[href='#{guestbook_notes_path}']", 1

    sign_in_as users(:one)
    get root_url
    assert_select ".guestbook-strip a[href='#{new_guestbook_note_path}'][data-turbo-frame=modal]", 1
  end
end
