require "test_helper"

class GuestbookTest < ActionDispatch::IntegrationTest
  MODAL = { "Turbo-Frame" => "modal" }.freeze

  setup do
    @player, @admin = users(:one), users(:two)
    @admin.update!(admin: true)
  end

  test "anyone can read approved notes, and only approved ones" do
    note(message: "First!!", status: "showing")
    note(message: "Still waiting")
    note(message: "Not this one", status: "hidden")

    get guestbook_notes_url
    assert_response :success
    assert_select "h1", "Guestbook"
    assert_select ".guestbook-note", 1
    assert_select ".guestbook-message", "First!!"
    assert_select "form[action^='/guestbook/']", 0
  end

  test "visitors are asked to sign in before signing" do
    get new_guestbook_note_url
    assert_redirected_to new_session_url
    assert_no_difference("GuestbookNote.count") { sign }
    assert_redirected_to new_session_url
  end

  test "a signed note waits for approval, and only its writer sees it" do
    sign_in_as @player
    get new_guestbook_note_url, headers: MODAL
    assert_select "dialog input[name='guestbook_note[name]'][value=?]", @player.name
    assert_select "dialog input[type=radio]", 5
    assert_select "dialog input[type=radio][value=yellow][checked]", 1

    assert_difference("GuestbookNote.count", 1) { sign(status: "showing") }
    assert_redirected_to guestbook_notes_url
    assert_predicate GuestbookNote.last, :status_waiting?
    assert_equal [ "Dot", "mint" ], GuestbookNote.last.then { |saved| [ saved.name, saved.color ] }

    follow_redirect!
    assert_select ".torn-paper", /Thanks for signing!/
    assert_select ".guestbook-message", "Hello from my save"

    sign_in_as @admin
    get guestbook_notes_url
    assert_select ".guestbook-note", 0
  end

  test "refuses links, long notes, empty ones and colors we don't have" do
    sign_in_as @player
    [ { message: "Cheats at https://free.example" }, { message: "visit simoleons.com now" }, { name: "www.simoleons" },
      { message: " " }, { message: "a" * 301 }, { name: "" }, { color: "plaid" } ].each do |mistake|
      assert_no_difference("GuestbookNote.count", mistake.inspect) { sign(**mistake, headers: MODAL) }
      assert_response :unprocessable_content
      assert_select "dialog .form-errors li", 1
    end

    assert_difference("GuestbookNote.count", 1) { sign(message: "Gen 9... finally done.Hooray") }
  end

  test "players can take down their own notes, and nobody else's" do
    mine, theirs = note(status: "showing"), note(user: @admin, status: "showing")
    sign_in_as @player
    get guestbook_notes_url
    assert_select "form[action='#{guestbook_note_path(mine)}']", 1
    assert_select "form[action='#{guestbook_note_path(theirs)}']", 0

    delete guestbook_note_url(mine)
    assert_not GuestbookNote.exists?(mine.id)
    delete guestbook_note_url(theirs)
    assert_response :not_found
  end

  test "long guestbooks have pages" do
    12.times { |number| note(message: "Note #{number}", status: "showing") }
    get guestbook_notes_url
    assert_select ".guestbook-note", 10
    assert_select ".short-pages", /12 notes, page 1 of 2/
    get guestbook_notes_url(page: 2)
    assert_select ".guestbook-note", 2
  end

  test "approving, hiding and deleting" do
    waiting = note(message: "Love this")
    sign_in_as @admin
    get guestbook_reviews_url
    assert_select ".private-tabs a[aria-current=page]", "Guestbook (1)"
    assert_select "#note-#{waiting.id}", /Love this/

    patch guestbook_review_url(waiting), params: { guestbook_note: { status: "showing" } }
    assert_predicate waiting.reload, :status_showing?
    patch guestbook_review_url(waiting), params: { guestbook_note: { status: "hidden" } }
    assert_predicate waiting.reload, :status_hidden?
    get guestbook_reviews_url(status: "hidden")
    assert_select "#note-#{waiting.id}", 1

    assert_difference("GuestbookNote.count", -1) { delete guestbook_review_url(waiting) }
  end

  test "players can't approve notes, or see the link to it" do
    waiting = note
    sign_in_as @player
    get guestbook_reviews_url
    assert_response :not_found
    patch guestbook_review_url(waiting), params: { guestbook_note: { status: "showing" } }
    assert_response :not_found
    delete guestbook_review_url(waiting)
    assert_response :not_found
    assert_predicate waiting.reload, :status_waiting?

    get root_url
    assert_select ".account-row a[href='#{stats_path}']", 0
    sign_in_as @admin
    get root_url
    assert_select ".account-row a[href='#{stats_path}']", "Behind the scenes"
  end

  test "notes go when their writer's account does" do
    note(status: "showing")
    @player.destroy!
    assert_equal 0, GuestbookNote.count
  end

  test "you get an email about each new note" do
    email = GuestbookMailer.signed(note(message: "Love this"))
    assert_equal [ Site::EMAIL ], email.to
    assert_match "Love this", email.body.to_s
    assert_match "/stats/guestbook", email.body.to_s
  end

  private

  def note(user: @player, message: "Hello", status: "waiting")
    user.guestbook_notes.create!(name: "Dot", message: message, status: status)
  end

  def sign(headers: {}, **details)
    post guestbook_notes_url, headers: headers, params: { guestbook_note: { message: "Hello from my save", name: "Dot", color: "mint", **details } }
  end
end
