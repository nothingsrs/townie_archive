require "test_helper"

class DynastiesControllerTest < ActionDispatch::IntegrationTest
  MODAL = { "Turbo-Frame" => "modal" }.freeze

  setup do
    sign_in_as users(:one)
    @dynasty = dynasties(:hartwell)
    @odessa = sims(:odessa)
    @mira = sims(:mira)
  end

  test "lists and searches the dynasties in the open save" do
    get dynasties_url
    assert_select "tbody th", 1
    assert_select ".stat-note", "50% of all Sims"
    assert_select ".stat-note", "Hartwell Legacy"
    assert_select ".stat-note", "of 1 dynasty"

    get dynasties_url, params: { q: "marlowe", sort: "largest" }
    assert_select ".empty-state strong", "No matching dynasties"
  end

  test "works without any dynasties, or without members" do
    DynastyMembership.delete_all
    get dynasties_url
    assert_response :success
    get dynasty_url(@dynasty)
    assert_select ".empty-state strong", "No members yet"

    Dynasty.destroy_all
    get dynasties_url
    assert_select ".empty-state strong", "No dynasties yet"
  end

  test "shows a dynasty, and the head has no Remove button" do
    get dynasty_url(@dynasty)
    assert_select "h3 a", "Odessa Hartwell"
    assert_select ".level dd", "Level 6 of 10"
    assert_select ".chip", "Caring"
    assert_select ".empty-state strong", "No alliances"
    assert_select ".chip", "1 member"
    assert_select ".chip", "Generation 2"
    assert_select ".photo-note", "Dynasty head"
    assert_select "button", text: "Remove", count: 0
  end

  test "points out a missing head" do
    dynasty_memberships(:odessa).update!(role: "heir")
    get dynasty_url(@dynasty)
    assert_select ".size-warning", /Odessa Hartwell is the heir/
  end

  test "cannot see or change another player's dynasty" do
    other = dynasties(:other_player)

    get dynasty_url(other)
    assert_response :not_found
    patch dynasty_url(other), params: { dynasty: { name: "Mine" } }
    assert_response :not_found
    delete dynasty_url(other)
    assert_response :not_found
    post dynasty_members_url(other), params: { sim_ids: [ @mira.id ] }
    assert_response :not_found
    post sim_dynasty_url(@mira), params: { dynasty_id: other.id }
    assert_response :not_found
    patch dynasty_value_url(other, "ideals"), params: { choices: [ "Bold" ] }
    assert_response :not_found
    assert_no_difference("DynastyRelationship.count") { post dynasty_relationships_url(@dynasty), params: { kind: "ally", dynasty_ids: [ other.id ] } }
  end

  test "adds a dynasty with a head" do
    get new_dynasty_url, headers: MODAL
    assert_select "option", "Mira"
    assert_select "option", text: "Odessa Hartwell", count: 0

    post dynasties_url, params: { dynasty: { name: "Marlowe Line", head_id: @mira.id } }
    assert_equal @mira, Dynasty.find_by!(name: "Marlowe Line").head
  end

  test "keeps the pop-up open when the name is missing" do
    post dynasties_url, headers: MODAL, params: { dynasty: { name: "" } }
    assert_response :unprocessable_content
    assert_select "dialog .form-errors"
  end

  test "edits a dynasty's name and generation, and its standing from the page" do
    get edit_dynasty_url(@dynasty), headers: MODAL
    assert_select "dialog select[name='dynasty[prestige]']", 0

    patch dynasty_url(@dynasty), params: { dynasty: { name: "Hartwell Line", generation: 4 } }
    assert_equal [ "Hartwell Line", 4 ], @dynasty.reload.then { |saved| [ saved.name, saved.generation ] }

    get dynasty_url(@dynasty)
    assert_select ".card:has(h2:contains('Standing')) a[href='#{edit_dynasty_standing_path(@dynasty)}']", "Change"
    get edit_dynasty_standing_url(@dynasty), headers: MODAL
    assert_select "option[selected]", "Level 8"

    patch dynasty_standing_url(@dynasty), params: { dynasty: { prestige: 7 } }
    assert_equal [ 7, 8 ], @dynasty.reload.then { |saved| [ saved.prestige, saved.unity ] }
    assert_redirected_to dynasty_url(@dynasty)
  end

  test "chooses ideals and skills" do
    get edit_dynasty_value_url(@dynasty, "ideals"), headers: MODAL
    assert_select "input[type=checkbox]", 13
    assert_select "input[checked][value=Caring]", 1

    patch dynasty_value_url(@dynasty, "ideals"), params: { choices: %w[Bold Jolly] }
    patch dynasty_value_url(@dynasty, "skills")
    assert_equal [ %w[Bold Jolly], [] ], [ @dynasty.reload.ideals, @dynasty.skills ]

    patch dynasty_value_url(@dynasty, "ideals"), headers: MODAL, params: { choices: Dynasty::IDEALS }
    assert_response :unprocessable_content
    assert_select "dialog .form-errors"

    get edit_dynasty_value_url(@dynasty, "name"), headers: MODAL
    assert_response :not_found
  end

  test "adds and removes allies and rivals" do
    marlowe = @dynasty.game_save.dynasties.create!(name: "Marlowe Line")

    get new_dynasty_relationship_url(@dynasty, kind: "rival"), headers: MODAL
    assert_select "label strong", "Marlowe Line"
    post dynasty_relationships_url(@dynasty), params: { kind: "rival", dynasty_ids: [ marlowe.id ] }
    assert_equal [ marlowe ], @dynasty.rivals.to_a

    get new_dynasty_relationship_url(@dynasty, kind: "ally"), headers: MODAL
    assert_select ".empty-state strong", "No dynasties to add"
    get dynasty_url(marlowe)
    assert_select ".chip", "Rival"
    get dynasties_url, params: { ideal: "Caring" }
    assert_select ".stat-note", "Hartwell Legacy and Marlowe Line"
    assert_select "tbody th", 1
    get confirm_destroy_dynasty_url(@dynasty), headers: MODAL
    assert_select "dialog p", /1 membership and 1 rivalry/

    delete dynasty_relationship_url(marlowe, @dynasty)
    assert_redirected_to dynasty_url(marlowe)
    assert_empty @dynasty.rivals
  end

  test "adds members, changes a role and removes a member" do
    get new_dynasty_member_url(@dynasty), headers: MODAL
    assert_select "input[type=checkbox]", 1

    post dynasty_members_url(@dynasty), params: { sim_ids: [ @mira.id, sims(:other_player).id ] }
    assert_equal 2, @dynasty.dynasty_memberships.count

    get edit_dynasty_member_url(@dynasty, @mira), headers: MODAL
    assert_select "option[selected]", "Member"
    assert_select "button", "Remove from dynasty"
    patch dynasty_member_url(@dynasty, @mira), params: { dynasty_membership: { role: "heir" } }
    assert_equal @mira, @dynasty.reload.heir

    delete dynasty_member_url(@dynasty, @mira)
    assert_redirected_to dynasty_url(@dynasty)
    assert_nil @mira.reload.dynasty
  end

  test "rejects a role that doesn't exist" do
    patch dynasty_member_url(@dynasty, @odessa), headers: MODAL, params: { dynasty_membership: { role: "villain" } }
    assert_response :unprocessable_content
  end

  test "the head cannot be removed" do
    assert_no_difference("DynastyMembership.count") { delete dynasty_member_url(@dynasty, @odessa) }
    assert_equal "Choose another head before removing this one.", flash[:alert]
  end

  test "a Sim's page shows their dynasty, or lets them join one" do
    get sim_url(@odessa)
    assert_select ".row-list a", "Hartwell Legacy"
    patch dynasty_member_url(@dynasty, @odessa), params: { from: "sim", dynasty_membership: { role: "head" } }
    assert_redirected_to sim_url(@odessa)
    get sim_url(@mira)
    assert_select ".empty-state strong", "No dynasty"

    get new_sim_dynasty_url(@mira), headers: MODAL
    assert_select "option", "Hartwell Legacy"
    post sim_dynasty_url(@mira), params: { dynasty_id: @dynasty.id }
    assert_redirected_to sim_url(@mira)
    assert_equal @dynasty, @mira.reload.dynasty
  end

  test "the Sim list shows and filters by dynasty" do
    get sims_url
    assert_select "td span", "Hartwell Legacy, head"
    assert_select "td span", "No dynasty"

    { "any" => "Odessa Hartwell", "none" => "Mira", @dynasty.id => "Odessa Hartwell" }.each do |dynasty, name|
      get sims_url, params: { dynasty: dynasty }
      assert_select "tbody th", 1
      assert_select "tbody th", /#{name}/
    end
  end

  test "the dashboard lists the largest dynasties and clubs" do
    get root_url
    assert_select "#dynasties-clubs a", "Hartwell Legacy"
    assert_select "#dynasties-clubs small", "No heir"
    assert_select "#dynasties-clubs .bar-list span", "Caring"
    assert_select "#dynasties-clubs a", "Garden Society"
  end

  test "asks before deleting, then deletes" do
    get confirm_destroy_dynasty_url(@dynasty), headers: MODAL
    assert_select "dialog p", /1 membership\b/

    assert_difference("Dynasty.count", -1) { delete dynasty_url(@dynasty) }
    assert_redirected_to dynasties_url
    assert Sim.exists?(@odessa.id)
  end
end
