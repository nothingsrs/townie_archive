require "test_helper"

class ClubLeadersTest < ActionDispatch::IntegrationTest
  setup do
    sign_in_as users(:one)
    @club = clubs(:garden_society)
    @odessa = sims(:odessa)
  end

  test "a club without a leader gets a warning that can be dismissed" do
    get club_url(@club)
    assert_select ".size-warning", text: /has no leader/, count: 0

    @club.update!(leader: nil)
    get club_url(@club)
    assert_select ".size-warning", /Garden Society has no leader. The game needs every club to have one/
    assert_select ".empty-state strong", "No leader yet"

    warning = css_select(".dismissible").find { |box| box.text.include?("has no leader") }
    post dismissed_warnings_url, params: warning.css("input[type=hidden]").to_h { |input| [ input["name"], input["value"] ] }.slice("key", "situation")
    get club_url(@club)
    assert_select ".size-warning", text: /has no leader/, count: 0
  end

  test "a dynasty without a head is pointed out, even before it has members" do
    dynasty = game_saves(:one).dynasties.create!(name: "Pixel Legacy")
    get dynasty_url(dynasty)
    assert_select ".size-warning", /Pixel Legacy has no head. The game needs every dynasty to have one/
  end

  test "a dynasty has a head card, like a club's leader card" do
    dynasty = dynasties(:hartwell)
    get dynasty_url(dynasty)
    assert_select ".card:has(h2:contains('Dynasty head')) h3", "Odessa Hartwell"
    assert_select "a[href='#{edit_dynasty_head_path(dynasty)}']", "Change"

    DynastyMembership.delete_all
    get dynasty_url(dynasty)
    assert_select ".card:has(h2:contains('Dynasty head')) .empty-state a[href='#{edit_dynasty_head_path(dynasty)}']", "Choose head"
  end

  test "choosing a head from the members makes the old head a member" do
    dynasty = dynasties(:hartwell)
    pip = game_saves(:one).sims.create!(first_name: "Pip")
    dynasty.dynasty_memberships.create!(sim: pip)

    get edit_dynasty_head_url(dynasty), headers: { "Turbo-Frame" => "modal" }
    assert_select "dialog input[type=radio][value='#{pip.id}']", 1
    assert_select "dialog input[type=radio][value='#{@odessa.id}']", 0

    patch dynasty_head_url(dynasty), params: { sim_id: pip.id }
    assert_equal pip, dynasty.reload.head
    assert_predicate dynasty_memberships(:odessa).reload, :role_member?
  end

  test "a Sim without a dynasty joins as its head" do
    dynasty = game_saves(:one).dynasties.create!(name: "Pixel Legacy")
    pip = game_saves(:one).sims.create!(first_name: "Pip")

    assert_difference("DynastyMembership.count", 1) { patch dynasty_head_url(dynasty), params: { sim_id: pip.id } }
    assert_equal pip, dynasty.reload.head
    get dynasty_url(dynasty)
    assert_select ".card:has(h2:contains('Dynasty head')) h3", "Pip"
  end

  test "can't take a Sim from another dynasty" do
    dynasty = game_saves(:one).dynasties.create!(name: "Pixel Legacy")
    assert_no_difference("DynastyMembership.count") { patch dynasty_head_url(dynasty), params: { sim_id: @odessa.id } }
    assert_equal dynasties(:hartwell), @odessa.reload.dynasty
  end

  test "deleting a leader says which clubs and dynasty need a new one" do
    get confirm_destroy_sim_url(@odessa), headers: { "Turbo-Frame" => "modal" }
    assert_select "dialog .size-warning", /Odessa Hartwell leads Garden Society and Hartwell Legacy. Each will need a new leader or head/

    delete sim_url(@odessa)
    assert_nil @club.reload.leader
    assert_nil dynasties(:hartwell).head
    get club_url(@club)
    assert_select ".size-warning", /has no leader/
  end

  test "deleting a Sim who leads nothing doesn't warn" do
    sim = game_saves(:one).sims.create!(first_name: "Pip")
    get confirm_destroy_sim_url(sim), headers: { "Turbo-Frame" => "modal" }
    assert_select "dialog .size-warning", 0
  end

  test "a club has a Change leader pop-up, like a dynasty's Change head" do
    get club_url(@club)
    assert_select ".card:has(h2:contains('Club leader')) a[href='#{edit_club_leader_path(@club)}']", "Change"

    pip = game_saves(:one).sims.create!(first_name: "Pip")
    get edit_club_leader_url(@club), headers: { "Turbo-Frame" => "modal" }
    assert_select "dialog input[type=radio][value='#{pip.id}']", 1
    assert_select "dialog input[type=radio][value='#{@odessa.id}']", 0, "the current leader isn't listed"

    patch club_leader_url(@club), params: { sim_id: pip.id }
    assert_equal pip, @club.reload.leader
    assert_includes @club.sims, pip, "a leader who wasn't a member joins"
    assert_includes @club.sims, @odessa, "the old leader stays a member"
  end

  test "a club's leader can be removed, and the empty card chooses one" do
    patch club_leader_url(@club), params: { remove: "1" }
    assert_nil @club.reload.leader
    assert_includes @club.sims, @odessa

    get club_url(@club)
    assert_select ".card:has(h2:contains('Club leader')) .empty-state a[href='#{edit_club_leader_path(@club)}']", "Choose leader"
  end

  test "a club's description changes from its own pop-up" do
    get edit_club_description_url(@club), headers: { "Turbo-Frame" => "modal" }
    assert_select "dialog textarea[name='club[description]']"

    patch club_description_url(@club), params: { club: { description: "We grow things." } }
    assert_equal "We grow things.", @club.reload.description
    get club_url(@club)
    assert_select ".torn-paper:has(h2:contains('About the club')) a[href='#{edit_club_description_path(@club)}']", "Change"
  end

  test "a dynasty has an heir card too, and its head can't become the heir" do
    dynasty = dynasties(:hartwell)
    get dynasty_url(dynasty)
    assert_select ".empty-state a[href='#{edit_dynasty_heir_path(dynasty)}']", "Choose heir"

    get edit_dynasty_heir_url(dynasty), headers: { "Turbo-Frame" => "modal" }
    assert_select "dialog h2", "Choose heir"
    assert_select "dialog input[type=radio][value='#{@odessa.id}']", 0

    patch dynasty_heir_url(dynasty), params: { sim_id: @odessa.id }
    assert_equal @odessa, dynasty.reload.head
    patch dynasty_heir_url(dynasty), params: { sim_id: sims(:mira).id }
    assert_equal [ @odessa, sims(:mira) ], dynasty.reload.then { |saved| [ saved.head, saved.heir ] }

    get dynasty_url(dynasty)
    assert_select ".card:has(h2:contains('Heir')) h3", "Mira"
  end
end
