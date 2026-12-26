require "test_helper"

class SaveLotsControllerTest < ActionDispatch::IntegrationTest
  MODAL = { "Turbo-Frame" => "modal" }.freeze

  setup do
    sign_in_as users(:one)
    @lot = save_lots(:crick_cabana)
    @locked = save_lots(:studio)
  end

  test "a locked lot has no build status or value" do
    get save_lot_url(@locked)
    assert_select "h2", "Look, but no building"
    assert_select "dt", text: "Lot value", count: 0
  end

  test "changes a build status and updates the totals" do
    patch save_lot_url(@lot), params: { save_lot: { build_status: "completed" } }, as: :turbo_stream

    assert_response :success
    assert @lot.reload.completed?
    assert_select "turbo-stream[target=world-stats]"
  end

  test "cannot see or change another player's lot" do
    game_saves(:two).add_missing_lots
    other = game_saves(:two).save_lots.first

    get save_lot_url(other)
    assert_response :not_found
    patch save_lot_url(other), params: { save_lot: { build_status: "completed" } }
    assert_response :not_found
  end

  test "cannot change a locked lot" do
    patch save_lot_url(@locked), params: { save_lot: { build_status: "completed" } }

    assert_redirected_to world_url(worlds(:del_sol_valley))
    assert @locked.reload.not_started?
  end

  test "shows a lot" do
    @lot.update!(name: "Fen Cottage", value: 48_000)
    get save_lot_url(@lot)

    assert_response :success
    assert_select "h1", "Fen Cottage"
    assert_select "dd", "§48,000"
    assert_select "dd", "Crick Cabana"
  end

  test "a locked lot has no edit button" do
    get save_lot_url(@locked)

    assert_response :success
    assert_select "a", text: "Edit", count: 0
  end

  test "the basics pop-up changes the lot type" do
    get basics_save_lot_url(@lot), headers: MODAL

    assert_response :success
    assert_select "dialog optgroup[label=Housing] option", "Residential"
  end

  test "saves changes from the pop-up" do
    patch save_lot_url(@lot), headers: MODAL, as: :turbo_stream,
          params: { save_lot: { name: "Fen Cottage", lot_type_id: lot_types(:gym).id, value: "48000", notes: "Cozy" } }

    assert_select "turbo-stream[action=redirect]"
    assert_equal [ "Fen Cottage", "Gym", 48_000 ], [ @lot.reload.name, @lot.lot_type.name, @lot.value ]
  end

  test "the edit pop-up keeps to the name, and the cards change the rest" do
    get edit_save_lot_url(@lot), headers: MODAL
    assert_select "dialog input[name='save_lot[name]']"
    assert_select "dialog select[name='save_lot[lot_type_id]']", 0
    assert_select "dialog select[name='save_lot[build_status]']", 0
    assert_select "dialog textarea[name='save_lot[notes]']", 0

    get save_lot_url(@lot)
    assert_select ".card:has(h2:contains('The basics')) a[href='#{basics_save_lot_path(@lot)}']", "Change"
    assert_select ".money a[href='#{value_save_lot_path(@lot)}']", "Add"
    assert_select ".record-notes a[href='#{notes_save_lot_path(@lot)}']", "Write a note"
    assert_select ".build-choices input[type=radio]", 3
    assert_select ".build-choices input[checked][value=not_started]", 1

    get value_save_lot_url(@lot), headers: MODAL
    assert_select "dialog input[name='save_lot[value]']"
    patch save_lot_url(@lot), headers: MODAL, as: :turbo_stream, params: { popup: "value", save_lot: { value: "52000" } }
    assert_select "turbo-stream[action=redirect]"
    assert_equal 52_000, @lot.reload.value

    get notes_save_lot_url(@lot), headers: MODAL
    patch save_lot_url(@lot), headers: MODAL, as: :turbo_stream, params: { popup: "notes", save_lot: { notes: "Beach shack" } }
    assert_equal "Beach shack", @lot.reload.notes
  end

  test "a card pop-up stays open with its own fields when something can't be saved" do
    patch save_lot_url(@lot), headers: MODAL, params: { popup: "value", save_lot: { value: "-5" } }
    assert_response :unprocessable_content
    assert_select "dialog h2", "Change lot value"
  end

  test "a locked lot's cards can't be changed" do
    get value_save_lot_url(@locked), headers: MODAL
    assert_redirected_to save_lot_url(@locked)
    get save_lot_url(@locked)
    assert_select ".record-actions, .money, .card a[data-turbo-frame=modal], .record-notes a", 0
    assert_select ".app-main h2", text: "Mods & CC", count: 0
  end

  test "keeps the pop-up open when the name is missing" do
    patch save_lot_url(@lot), headers: MODAL, params: { save_lot: { name: "" } }

    assert_response :unprocessable_content
    assert_select "dialog .form-errors"
  end

  test "resets a lot to its default" do
    @lot.update!(name: "Fen Cottage", lot_type: lot_types(:gym), build_status: "completed", value: 5, notes: "Cozy")
    patch reset_save_lot_url(@lot)

    @lot.reload
    assert_redirected_to save_lot_url(@lot)
    assert_equal "Crick Cabana", @lot.name
    assert_equal lot_types(:residential), @lot.lot_type
    assert @lot.not_started?
    assert_nil @lot.value
    assert_nil @lot.notes
  end

  test "a locked lot cannot be reset" do
    patch reset_save_lot_url(@locked)
    assert_redirected_to save_lot_url(@locked)
    assert_equal "Movie Studio can't be edited.", flash[:alert]
  end

  test "shows who lives on a lot" do
    households(:willow_fen).update!(save_lot: @lot)
    get save_lot_url(@lot)

    assert_select ".chip", "Occupied"
    assert_select "dd a", "Willow Fen"
  end

  test "asks where everyone goes before an occupied lot changes type" do
    households(:willow_fen).update!(save_lot: @lot)
    patch save_lot_url(@lot), headers: MODAL, params: { save_lot: { name: "Fen Gym", lot_type_id: lot_types(:gym).id } }

    assert_response :unprocessable_content
    assert_select "dialog h2", "Move households out first"
    assert_select "input[type=hidden][value='Fen Gym']"
    assert_equal lot_types(:residential), @lot.reload.lot_type
  end

  test "moves everyone out and changes the type together" do
    household = households(:willow_fen)
    household.update!(save_lot: @lot)
    patch save_lot_url(@lot), headers: MODAL, as: :turbo_stream,
          params: { save_lot: { name: "Fen Gym", lot_type_id: lot_types(:gym).id }, homes: { household.id => "" } }

    assert_select "turbo-stream[action=redirect]"
    assert_equal [ "Fen Gym", lot_types(:gym) ], [ @lot.reload.name, @lot.lot_type ]
    assert_nil household.reload.save_lot
  end

  test "a missing name is fixed before moving anyone" do
    households(:willow_fen).update!(save_lot: @lot)
    patch save_lot_url(@lot), headers: MODAL, params: { save_lot: { name: "", lot_type_id: lot_types(:gym).id } }

    assert_select "dialog h2", "Edit lot"
  end

  test "resetting asks where everyone goes if they can't stay" do
    household = households(:willow_fen)
    household.update!(save_lot: @lot)
    lots(:crick_cabana).update!(lot_type: lot_types(:gym))

    get confirm_reset_save_lot_url(@lot), headers: MODAL
    assert_select "select[name='homes[#{household.id}]']"
    patch reset_save_lot_url(@lot)
    assert_response :unprocessable_content
    patch reset_save_lot_url(@lot), params: { homes: { household.id => "" } }
    assert_redirected_to save_lot_url(@lot)
    assert_nil household.reload.save_lot
  end

  test "chooses a rental's owner" do
    @lot.update!(lot_type: lot_types(:rental))
    get owner_save_lot_url(@lot), headers: MODAL
    assert_response :success

    patch save_lot_url(@lot), headers: MODAL, as: :turbo_stream, params: { save_lot: { owner_id: households(:vatore).id } }
    get save_lot_url(@lot)
    assert_select "h3", "Vatore household"
    assert_select "strong", "No units yet"
  end

  test "resetting a rental clears its owner and empty units" do
    lots(:crick_cabana).update!(lot_type: lot_types(:rental))
    @lot.update!(lot_type: lot_types(:rental), owner: households(:vatore))
    lived_in, _empty = @lot.units.create!([ { name: "Unit 1" }, { name: "Unit 2" } ])
    households(:willow_fen).update!(home_choice: "unit-#{lived_in.id}")

    patch reset_save_lot_url(@lot)
    assert_nil @lot.reload.owner
    assert_equal [ lived_in ], @lot.units.to_a
  end

  test "chooses the owner of a business" do
    @lot.update!(lot_type: LotType.create!(name: "Restaurant", category: "Food, shops and services"))
    game_saves(:one).update!(default_rental_owner: households(:vatore))

    get save_lot_url(@lot)
    assert_select ".empty-state strong", "No owner"
    get owner_save_lot_url(@lot), headers: MODAL
    assert_select "option", "No owner"

    patch save_lot_url(@lot), headers: MODAL, as: :turbo_stream, params: { save_lot: { owner_id: households(:willow_fen).id } }
    get save_lot_url(@lot)
    assert_select "h3", "Willow Fen"
    assert_select "p", "Owner of this business"
  end

  test "an empty home's Add household lists households to move in, with a link to create one" do
    home = save_lots(:crick_cabana)
    home.households.each { |household| household.update!(home_choice: nil) }
    pip = game_saves(:one).households.create!(name: "Pip Family")

    get save_lot_url(home)
    assert_select ".empty-state a[href='#{occupant_save_lot_path(home)}']", "Add household"

    get occupant_save_lot_url(home), headers: MODAL
    assert_select "dialog input[type=radio][value='#{pip.id}']"
    assert_select "dialog a[href='#{new_household_path(lot: home.id)}']"

    patch move_in_save_lot_url(home), params: { household_id: pip.id }
    assert_equal home, pip.reload.save_lot

    get save_lot_url(home)
    assert_select ".card:has(h2:contains('Who lives here')) a[href='#{occupant_save_lot_path(home)}']", "Change"
  end

  test "changing who lives on a lot moves the old household out, and Move out leaves it empty" do
    home = save_lots(:crick_cabana)
    home.households.each { |household| household.update!(home_choice: nil) }
    first, second = %w[First Second].map { |name| game_saves(:one).households.create!(name: name) }
    first.update!(home_choice: "lot-#{home.id}")

    patch move_in_save_lot_url(home), params: { household_id: second.id }
    assert_equal [ nil, home ], [ first.reload.save_lot, second.reload.save_lot ]

    patch move_in_save_lot_url(home), params: { move_out: "1" }
    assert_nil second.reload.save_lot
  end

  test "a home shows who lives there, and offers a business to run from it" do
    get save_lot_url(@lot)
    assert_select ".empty-state strong", text: "No small business here yet", count: 0

    households(:willow_fen).update!(home_choice: "lot-#{@lot.id}")
    get save_lot_url(@lot)
    assert_select ".hand-line", "Odessa, with Clover"
    assert_select ".empty-state strong", "No small business here yet"
  end

  test "changing the lot value from a household's page goes back to the household" do
    household = households(:willow_fen)
    household.update!(home_choice: "lot-#{@lot.id}")
    get value_save_lot_url(@lot, household_id: household.id), headers: MODAL
    assert_select "input[type=hidden][name=household_id][value='#{household.id}']"

    patch save_lot_url(@lot), headers: MODAL, params: { popup: "value", household_id: household.id, save_lot: { value: "9000" } }
    assert_redirected_to household_url(household)
    assert_equal 9_000, @lot.reload.value
  end

  test "an apartment can't change lot type, but goes back to being one with Reset" do
    apartment = LotType.create!(name: "Apartment", category: "Housing", residential: true)
    @lot.lot.update!(lot_type: apartment)
    @lot.update_columns(lot_type_id: apartment.id)

    get save_lot_url(@lot)
    assert_select "a[href='#{basics_save_lot_path(@lot)}']", 0
    get basics_save_lot_url(@lot), headers: MODAL
    assert_redirected_to save_lot_url(@lot)
    patch save_lot_url(@lot), headers: MODAL, params: { popup: "basics", save_lot: { lot_type_id: lot_types(:gym).id } }
    assert_response :unprocessable_content
    assert_equal apartment, @lot.reload.lot_type

    @lot.update_columns(lot_type_id: lot_types(:gym).id)
    patch reset_save_lot_url(@lot)
    assert_equal apartment, @lot.reload.lot_type
  end

  test "an ordinary lot can't become an apartment" do
    apartment = LotType.create!(name: "Apartment", category: "Housing", residential: true)
    get basics_save_lot_url(@lot), headers: MODAL
    assert_select "dialog option", text: "Apartment", count: 0

    patch save_lot_url(@lot), headers: MODAL, params: { popup: "basics", save_lot: { lot_type_id: apartment.id } }
    assert_response :unprocessable_content
    assert_equal lot_types(:residential), @lot.reload.lot_type
  end
end
