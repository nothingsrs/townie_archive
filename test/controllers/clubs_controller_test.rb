require "test_helper"

class ClubsControllerTest < ActionDispatch::IntegrationTest
  MODAL = { "Turbo-Frame" => "modal" }.freeze

  setup do
    sign_in_as users(:one)
    @club = clubs(:garden_society)
    @mira = sims(:mira)
  end

  test "lists and filters the clubs in the open save" do
    get clubs_url
    assert_response :success
    assert_select "tbody th", 1
    assert_select ".stat-note", "50% of all Sims"

    get clubs_url, params: { joining: "invite", sort: "largest" }
    assert_select ".empty-state strong", "No matching clubs"
  end

  test "works without any clubs" do
    Club.destroy_all
    get clubs_url
    assert_select ".empty-state strong", "No clubs yet"
  end

  test "works when no club has members" do
    ClubMembership.delete_all
    get clubs_url
    assert_response :success
  end

  test "shows a club with its leader and members" do
    get club_url(@club)
    assert_response :success
    assert_select "h3", "Odessa Hartwell"
    assert_select ".photo-note", "Club leader"
    assert_select "button", text: "Remove", count: 0
  end

  test "shows a club without a leader or members" do
    get club_url(game_saves(:one).clubs.create!(name: "Pixel Pals"))
    assert_select ".empty-state strong", "No leader yet"
    assert_select ".empty-state strong", "No members yet"
  end

  test "cannot see, change or delete another player's club" do
    other = clubs(:other_player)

    get club_url(other)
    assert_response :not_found
    patch club_url(other), params: { club: { name: "Mine" } }
    assert_response :not_found
    delete club_url(other)
    assert_response :not_found
    post club_members_url(other), params: { sim_ids: [ @mira.id ] }
    assert_response :not_found
  end

  test "adds a club with a leader" do
    get new_club_url, headers: MODAL
    assert_response :success

    post clubs_url, params: { club: { name: "Pixel Pals", leader_id: @mira.id, joining: "invite" } }
    assert_equal [ @mira ], Club.find_by!(name: "Pixel Pals").sims.to_a
  end

  test "keeps the pop-up open when the name is missing" do
    post clubs_url, headers: MODAL, params: { club: { name: "" } }
    assert_response :unprocessable_content
    assert_select "dialog .form-errors"
  end

  test "edits a club's name and joining, with the leader and description on the page" do
    get edit_club_url(@club), headers: MODAL
    assert_select "dialog input[name='club[name]']"
    assert_select "dialog select[name='club[leader_id]']", 0
    assert_select "dialog textarea[name='club[description]']", 0

    patch club_url(@club), headers: MODAL, as: :turbo_stream, params: { club: { name: "Garden Guild", joining: "invite" } }
    assert_equal [ "Garden Guild", "invite" ], @club.reload.then { |saved| [ saved.name, saved.joining ] }
  end

  test "adds and removes members" do
    get new_club_member_url(@club), headers: MODAL
    assert_select "label strong", "Mira"

    post club_members_url(@club), params: { sim_ids: [ @mira.id, sims(:other_player).id ] }
    assert_equal 2, @club.club_memberships.count

    delete club_member_url(@club, @mira)
    assert_redirected_to club_url(@club)
    assert_equal [ sims(:odessa) ], @club.sims.reload.to_a
  end

  test "the leader cannot be removed" do
    assert_no_difference("ClubMembership.count") { delete club_member_url(@club, sims(:odessa)) }
    assert_equal "Choose another leader before removing this one.", flash[:alert]
  end

  test "asks before deleting, then deletes" do
    get confirm_destroy_club_url(@club), headers: MODAL
    assert_select "dialog h2", "Delete Garden Society?"

    assert_difference("Club.count", -1) { delete club_url(@club) }
    assert_redirected_to clubs_url
  end
end
