require "test_helper"

# Requirements, hangouts and activities on a club's page
class ClubDetailsTest < ActionDispatch::IntegrationTest
  MODAL = { "Turbo-Frame" => "modal" }.freeze

  setup do
    sign_in_as users(:one)
    @club = clubs(:garden_society)
  end

  test "a club without details offers to add them" do
    get club_url(@club)
    [ "No requirements", "No hangout", "No activities yet" ].each { |text| assert_select ".empty-state strong", text }
  end

  test "adds several requirements at once, and removes one" do
    get new_club_requirement_url(@club), headers: MODAL
    assert_select "[data-kind=skill] input", 1
    assert_select "[data-kind=age] input", 5

    post club_requirements_url(@club), params: { choices: [ "skill:Gardening", "age:Adult", "age:Elder" ], level: "2" }
    get club_url(@club)
    assert_select ".requirement strong", "Gardening level 2 or higher"
    assert_select ".requirement span", "or"

    get new_club_requirement_url(@club), headers: MODAL
    assert_select "[data-kind=age] input", 3

    delete club_requirement_url(@club, @club.requirements.first)
    assert_equal 2, @club.requirements.reload.count
  end

  test "keeps the pop-up open, and saves nothing, when a choice is missing or wrong" do
    [ nil, [ "age:Teen", "age:Ancient" ] ].each do |choices|
      post club_requirements_url(@club), headers: MODAL, params: { choices: choices }
      assert_response :unprocessable_content
      assert_select "dialog .form-errors"
    end

    assert_empty @club.requirements.reload
  end

  test "warns about members who don't meet a requirement, but still lets them join" do
    @club.requirements.create!(choice: "age:Elder")

    get new_club_member_url(@club), headers: MODAL
    assert_select ".unmet", "Doesn't meet: age"

    post club_members_url(@club), params: { sim_ids: [ sims(:mira).id ] }
    assert_includes @club.sims, sims(:mira)

    get club_url(@club)
    assert_select ".size-warning strong", "1 member doesn't meet this club's requirements."
    assert_select ".unmet", 1
  end

  test "meets at a member's home, at any lot of a type, or nowhere" do
    lot = save_lots(:crick_cabana)
    households(:willow_fen).update!(save_lot: lot)

    get edit_club_hangout_url(@club), headers: MODAL
    assert_select "optgroup[label='Willow Creek'] option", "Crick Cabana · Odessa Hartwell's home"
    assert_select "option", "Any gym"
    assert_select "option", text: "Any residential", count: 0

    patch club_hangout_url(@club), params: { club: { hangout_choice: "lot-#{lot.id}" } }
    assert_equal "Garden Society now meets at Crick Cabana.", flash[:notice]
    get club_url(@club)
    assert_select "h3", "Crick Cabana"

    patch club_hangout_url(@club), params: { club: { hangout_choice: "type-#{lot_types(:gym).id}" } }
    get club_url(@club)
    assert_select "h3", "Any gym"

    patch club_hangout_url(@club), params: { club: { hangout_choice: "" } }
    assert_equal "Garden Society has no hangout now.", flash[:notice]
  end

  test "meets at community lots, but not at homes without a member" do
    lot = save_lots(:crick_cabana)
    get edit_club_hangout_url(@club), headers: MODAL
    assert_select "option", text: /Crick Cabana/, count: 0

    [ "lot-#{lot.id}", "type-#{lot_types(:residential).id}" ].each do |choice|
      patch club_hangout_url(@club), headers: MODAL, params: { club: { hangout_choice: choice } }
      assert_response :unprocessable_content
    end

    lot.update!(lot_type: lot_types(:gym))
    patch club_hangout_url(@club), params: { club: { hangout_choice: "lot-#{lot.id}" } }
    assert_equal lot, @club.reload.hangout_lot
  end

  test "says when a hangout isn't a member's home anymore" do
    households(:willow_fen).update!(save_lot: save_lots(:crick_cabana))
    @club.update!(hangout_lot: save_lots(:crick_cabana))
    get club_url(@club)
    assert_select ".size-warning", 0

    households(:willow_fen).update!(save_lot: nil)
    get club_url(@club)
    assert_select ".size-warning", 1
  end

  test "cannot meet at a lot in another save" do
    game_saves(:two).add_missing_lots
    patch club_hangout_url(@club), headers: MODAL,
          params: { club: { hangout_choice: "lot-#{game_saves(:two).save_lots.first.id}" } }

    assert_response :unprocessable_content
    assert_nil @club.reload.hangout_lot
  end

  test "chooses activities" do
    get edit_club_activities_url(@club), headers: MODAL
    assert_select "input[type=checkbox]", 2

    patch club_activities_url(@club), params: { activity_ids: [ activities(:garden).id ] }
    get club_url(@club)
    assert_select ".activity-chips li", "Tend Garden"

    get edit_club_activities_url(@club), headers: MODAL
    assert_select "input[checked]", 1

    patch club_activities_url(@club)
    assert_empty @club.activities.reload
  end

  test "cannot change another player's club" do
    other = clubs(:other_player)

    post club_requirements_url(other), params: { club_requirement: { choice: "age:Teen" } }
    assert_response :not_found
    patch club_hangout_url(other), params: { club: { hangout_choice: "" } }
    assert_response :not_found
    patch club_activities_url(other)
    assert_response :not_found
  end
end
