require "test_helper"

class UnitsControllerTest < ActionDispatch::IntegrationTest
  MODAL = { "Turbo-Frame" => "modal" }.freeze

  setup do
    sign_in_as users(:one)
    @household = households(:willow_fen)
    @lot = save_lots(:crick_cabana)
    @lot.update!(lot_type: lot_types(:rental))
  end

  test "adds a unit with a household" do
    get new_save_lot_unit_url(@lot), headers: MODAL
    assert_select "input[value='Unit 1']"

    post save_lot_units_url(@lot), params: { unit: { name: "Unit 1", resident_id: @household.id } }
    assert_redirected_to save_lot_url(@lot)
    assert_equal @household, @lot.units.first.household

    get save_lot_url(@lot)
    assert_select ".chip", "1 of 1 unit occupied"
  end

  test "shows a unit's rating, rules and rent, and only what's filled in" do
    unit = @lot.units.create!(name: "Unit 1")
    get save_lot_url(@lot)
    assert_select ".unit-heading .chip, .stars", 0

    patch unit_url(unit), params: { unit: { name: "Unit 1", value: "48000", rent_per_day: "65", lease_days: "7", rating: "3", rules: [ "", "No Pets" ] } }
    get save_lot_url(@lot)
    assert_select ".unit-heading .chip", "No Pets"
    assert_select ".stars[aria-label='Rated 3 out of 5 stars']"
    assert_select ".row-note", "Worth §48,000 · §65 rent a day · 7-day lease"

    get edit_unit_url(unit), headers: MODAL
    assert_select "input[value='No Pets'][checked]"
    patch unit_url(unit), params: { unit: { rating: "", rules: [ "" ] } }
    assert_equal [ nil, [] ], [ unit.reload.rating, unit.rules ]
  end

  test "keeps the pop-up open when the name is taken" do
    @lot.units.create!(name: "Unit 1")
    post save_lot_units_url(@lot), headers: MODAL, params: { unit: { name: "unit 1", resident_id: "" } }

    assert_response :unprocessable_content
    assert_select "dialog .form-errors"
  end

  test "edits and removes a unit" do
    unit = @lot.units.create!(name: "Unit 1", resident_id: @household.id)
    get edit_unit_url(unit), headers: MODAL
    assert_select "option[selected]", 1

    patch unit_url(unit), params: { unit: { name: "Loft" } }
    assert_equal "Loft", unit.reload.name
    assert_equal @household, unit.household

    assert_difference("Unit.count", -1) { delete unit_url(unit) }
    assert_nil @household.reload.save_lot
  end

  test "cannot use another player's lots, units or households" do
    unit = @lot.units.create!(name: "Unit 1")
    patch unit_url(unit), params: { unit: { name: "Unit 1", resident_id: households(:other_player).id } }
    assert_response :not_found

    sign_in_as users(:two)
    post save_lot_units_url(@lot), params: { unit: { name: "Mine" } }
    assert_response :not_found
    patch unit_url(unit), params: { unit: { name: "Mine" } }
    assert_response :not_found
  end
end
