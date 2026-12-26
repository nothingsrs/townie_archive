require "test_helper"

class HouseholdsControllerTest < ActionDispatch::IntegrationTest
  MODAL = { "Turbo-Frame" => "modal" }.freeze

  setup do
    sign_in_as users(:one)
    @household = households(:willow_fen)
    @lot = save_lots(:crick_cabana)
  end

  test "lists the households in the open save" do
    get households_url

    assert_response :success
    assert_select "tbody th", 2
    assert_select "th", text: "Someone else", count: 0
  end

  test "stats cards sum up the households, and open the ones they count" do
    get households_url
    assert_select ".stat-note", "1 EA family, 1 of your own"
    assert_select ".stat-note", "1 Sim, 1 pet"

    households(:willow_fen).update!(save_lot: save_lots(:crick_cabana))
    get households_url
    get css_select(".stat-link[aria-label^='Townies: 1']").first["href"]
    assert_select "tbody th", "Vatore household"
    get css_select(".stat-link[aria-label^='Highest generation: 2']").first["href"]
    assert_select "tbody th", "Willow Fen"
  end

  test "filters the list" do
    get households_url, params: { q: "fen" }

    assert_select "tbody th", 1
    assert_select "[role=status]", "1 household"
  end

  test "splits a long list into pages" do
    10.times { |n| game_saves(:one).households.create!(name: "Family #{n}") }

    get households_url, params: { page: 2 }
    assert_select "tbody th", 2
    get households_url, params: { page: 99 }
    assert_response :success
  end

  test "shows a message when there are no households" do
    Household.destroy_all
    get households_url
    assert_select ".empty-state strong", "No households yet"
  end

  test "shows a household with its lot and pets" do
    @lot.update!(value: 48_000)
    @household.update!(save_lot: @lot, notes: "Cozy")
    get household_url(@household)

    assert_response :success
    assert_select "dd", "§98,000"
    assert_select "dd", "§48,000"
    assert_select "dd a", "Crick Cabana"
    assert_select ".row-list strong", "Clover"
  end

  test "cannot see, change or delete another player's household" do
    other = households(:other_player)

    get household_url(other)
    assert_response :not_found
    patch household_url(other), params: { household: { name: "Mine now" } }
    assert_response :not_found
    delete household_url(other)
    assert_response :not_found
  end

  test "opens the form with a lot already chosen" do
    get new_household_url(lot: @lot.id), headers: MODAL

    assert_response :success
    assert_select "optgroup[label='Willow Creek'] option[selected]", 1
  end

  test "adds a household to a lot" do
    post households_url, headers: MODAL, as: :turbo_stream,
         params: { household: { name: "The Marlowes", home_choice: "lot-#{@lot.id}", funds: "312000", generation: "5" } }

    assert_select "turbo-stream[action=redirect]"
    assert_equal "The Marlowes", @lot.reload.household.name
  end

  test "keeps the pop-up open when something is wrong" do
    post households_url, headers: MODAL, params: { household: { name: "", generation: "1" } }
    assert_response :unprocessable_content
    assert_select "dialog .form-errors"
  end

  test "edits a household from the pop-up" do
    get edit_household_url(@household), headers: MODAL
    assert_select "dialog input[name='household[name]']"
    assert_select "dialog input[name='household[funds]']", 0, "funds change from the Finances card"

    patch household_url(@household), headers: MODAL, as: :turbo_stream, params: { household: { roommates: "1" } }
    assert @household.reload.roommates?
  end

  test "asks before deleting, then deletes" do
    get confirm_destroy_household_url(@household), headers: MODAL
    assert_select "dialog h2", "Delete Willow Fen?"

    assert_difference("Household.count", -1) { delete household_url(@household) }
    assert_redirected_to households_url
  end

  test "moves a household into a unit and lists the rentals it owns" do
    @lot.update!(lot_type: lot_types(:rental), owner: @household)
    unit = @lot.units.create!(name: "Unit 1")

    patch household_url(@household), params: { household: { home_choice: "unit-#{unit.id}" } }
    get household_url(@household)

    assert_select "dd a", "Crick Cabana, Unit 1"
    assert_select "h2", "Lots owned"
  end

  test "shows the type, Sims and a warning when there are too many" do
    get household_url(@household)
    assert_select ".chip", "Small family"
    assert_select ".key-details dd", "1 Sim, 1 pet"
    assert_select ".row-list a", "Odessa Hartwell"
    assert_select ".size-warning", 0

    7.times { |n| game_saves(:one).sims.create!(first_name: "Sim #{n}", household: @household) }
    get household_url(@household)
    assert_select ".size-warning strong", "Willow Fen has 9 members."
  end

  test "filters by type" do
    get households_url, params: { type: "small" }
    assert_select "tbody th", 1
    assert_select ".cell-members span", "1 Sim"
    assert_select "td small", "1 pet"
  end
end
