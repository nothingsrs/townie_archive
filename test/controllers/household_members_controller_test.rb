require "test_helper"

class HouseholdMembersControllerTest < ActionDispatch::IntegrationTest
  MODAL = { "Turbo-Frame" => "modal" }.freeze

  setup do
    sign_in_as users(:one)
    @household = households(:willow_fen)
  end

  test "offers only Sims without a household" do
    get new_household_member_url(@household), headers: MODAL
    assert_response :success
    assert_select "input[type=checkbox]", 1
    assert_select "label strong", "Mira"
  end

  test "adds the chosen Sims, but never another player's or one who has a household" do
    other = sims(:other_player)
    housed = game_saves(:one).sims.create!(first_name: "Caleb", household: households(:vatore))

    post household_members_url(@household), params: { sim_ids: [ sims(:mira).id, other.id, housed.id ] }
    assert_redirected_to household_url(@household)
    assert_equal @household, sims(:mira).reload.household
    assert_nil other.reload.household
    assert_equal households(:vatore), housed.reload.household
  end

  test "removes a Sim from the household without deleting them" do
    assert_no_difference("Sim.count") { delete household_member_url(@household, sims(:odessa)) }
    assert_nil sims(:odessa).reload.household
  end

  test "cannot change another player's household" do
    get new_household_member_url(households(:other_player)), headers: MODAL
    assert_response :not_found
  end
end
