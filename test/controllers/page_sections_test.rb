require "test_helper"

# Each card on a Sim's or household's page changes from its own pop-up, and Edit keeps to the top of the page
class PageSectionsTest < ActionDispatch::IntegrationTest
  MODAL = { "Turbo-Frame" => "modal" }.freeze

  setup do
    sign_in_as users(:one)
    @odessa = sims(:odessa) # an elder, in Willow Fen
    @household = households(:willow_fen)
  end

  test "every Sim card links to its own pop-up" do
    get sim_url(@odessa)
    %w[basics university household notes].each do |section|
      assert_select "a[href='#{edit_sim_section_path(@odessa, section)}']", minimum: 1
    end

    get edit_sim_section_url(@odessa, "basics"), headers: MODAL
    assert_select "dialog h2", "Change the basics"
    assert_select "dialog select[name='sim[age]']"
    assert_select "dialog select[name='sim[career_id]']"
    assert_select "dialog input[name='sim[first_name]']", 0
  end

  test "a Sim's card saves only its own fields" do
    patch sim_section_url(@odessa, "notes"), params: { sim: { notes: "Loves gardening", first_name: "Changed" } }
    assert_redirected_to sim_url(@odessa)
    assert_equal [ "Loves gardening", "Odessa" ], @odessa.reload.then { |sim| [ sim.notes, sim.first_name ] }
  end

  test "a Sim without a household chooses one from the card, not Edit" do
    @odessa.update!(household: nil)
    get sim_url(@odessa)
    assert_select ".facts a[href='#{edit_sim_section_path(@odessa, "household")}']", "Choose a household"

    get edit_sim_section_url(@odessa, "household"), headers: MODAL
    assert_select "dialog select[name='sim[household_choice]']"

    patch sim_section_url(@odessa, "household"), params: { sim: { household_choice: @household.id } }
    assert_equal @household, @odessa.reload.household
  end

  test "an unknown card, or opening one by its address, goes back to the page" do
    get edit_sim_section_url(@odessa, "basics")
    assert_redirected_to sim_url(@odessa)

    get edit_sim_section_url(@odessa, "nonsense"), headers: MODAL
    assert_response :not_found
  end

  test "every household card links to its own pop-up, and saves only its own fields" do
    get household_url(@household)
    %w[basics finances notes].each do |section|
      assert_select "a[href='#{edit_household_section_path(@household, section)}']", minimum: 1
    end

    get edit_household_section_url(@household, "finances"), headers: MODAL
    assert_select "dialog input[name='household[funds]']"

    name = @household.name
    patch household_section_url(@household, "finances"), params: { household: { funds: 42_000, name: "Changed" } }
    assert_redirected_to household_url(@household)
    assert_equal [ 42_000, name ], @household.reload.then { |saved| [ saved.funds, saved.name ] }

    get edit_household_section_url(@household, "basics"), headers: MODAL
    assert_select "dialog input[name='household[generation]']"
    patch household_section_url(@household, "basics"), params: { household: { generation: 4, roommates: "1" } }
    assert_equal [ 4, true ], @household.reload.then { |saved| [ saved.generation, saved.roommates? ] }
  end

  test "a household without a home gets one from the Home card" do
    @household.update!(home_choice: nil)
    get household_url(@household)
    assert_select ".card:has(h2:contains('Home')) .empty-state a[href='#{edit_household_section_path(@household, "home")}']", "Assign lot"

    get edit_household_section_url(@household, "home"), headers: MODAL
    assert_select "dialog select[name='household[home_choice]']"
  end
end
