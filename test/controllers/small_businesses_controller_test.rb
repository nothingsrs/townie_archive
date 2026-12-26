require "test_helper"

class SmallBusinessesControllerTest < ActionDispatch::IntegrationTest
  MODAL = { "Turbo-Frame" => "modal" }.freeze

  setup do
    sign_in_as users(:one)
    @odessa = sims(:odessa)
    @lot = save_lots(:crick_cabana)
    @lot.update!(lot_type: LotType.create!(name: LotType::VENUE, category: "Businesses"))
  end

  test "adds a business from a Sim's page" do
    get sim_url(@odessa)
    assert_select ".empty-state strong", "No small businesses"

    get new_small_business_url(owner: @odessa.id), headers: MODAL
    assert_select "option[selected]", "Odessa Hartwell"

    post small_businesses_url, params: { small_business: { name: "Silver Thread", kind: "Boutique", owner_id: @odessa.id, location: "home" } }
    assert_redirected_to sim_url(@odessa)
    get sim_url(@odessa)
    assert_select "strong", "Silver Thread"
    assert_select "small", "Boutique · No home yet"
  end

  test "adds and edits a business from a venue's page" do
    get save_lot_url(@lot)
    assert_select ".empty-state strong", "No small business"

    get new_small_business_url(lot: @lot.id, from: "lot"), headers: MODAL
    assert_select "input[type=hidden][name=lot][value='#{@lot.id}']"
    assert_select "dialog select[name='small_business[location]']", 0

    post small_businesses_url, params: { from: "lot", lot: @lot.id, small_business: { name: "Seed & Sprig", owner_id: @odessa.id } }
    assert_redirected_to save_lot_url(@lot)
    get save_lot_url(@lot)
    assert_select "h3", "Seed & Sprig"
    assert_select ".place a", "Odessa Hartwell"

    get edit_small_business_url(SmallBusiness.last, from: "lot"), headers: MODAL
    assert_select "input[name=from][value=lot]"
    delete small_business_url(SmallBusiness.last), params: { from: "lot" }
    assert_redirected_to save_lot_url(@lot)
  end

  test "says when the home lot's type changes" do
    LotType.create!(name: LotType::HOME_BUSINESS, category: "Housing", residential: true)
    @lot.update!(lot_type: lot_types(:residential))
    @odessa.household.update!(save_lot: @lot)

    post small_businesses_url, params: { small_business: { name: "Silver Thread", owner_id: @odessa.id, location: "home" } }
    assert_equal "Silver Thread added. #{@lot.name} is now a Small Business Residential lot.", flash[:notice]
  end

  test "a rental doesn't list home businesses, but the Sim's page explains why" do
    @lot.update!(lot_type: lot_types(:residential))
    @odessa.household.update!(save_lot: @lot)
    @odessa.small_businesses.create!(game_save: @odessa.game_save, name: "Silver Thread", location: "home")

    get save_lot_url(@lot)
    assert_select "h2", "Run from home"

    @lot.update_columns(lot_type_id: lot_types(:rental).id)
    get save_lot_url(@lot)
    assert_select "h2", text: "Run from home", count: 0
    get sim_url(@odessa)
    assert_select ".size-warning", /Silver Thread can't run from/
  end

  test "keeps the pop-up open when something is missing" do
    post small_businesses_url, headers: MODAL, params: { small_business: { name: "", owner_id: "", location: "home" } }
    assert_response :unprocessable_content
    assert_select "dialog .form-errors li", 2
  end

  test "cannot change another player's business" do
    business = game_saves(:two).small_businesses.create!(name: "Theirs", owner: sims(:other_player))

    patch small_business_url(business), params: { small_business: { name: "Mine" } }
    assert_response :not_found
    delete small_business_url(business)
    assert_response :not_found
  end

  test "from a home's page, only the Sims who live there can own it, and it stays at home" do
    @lot.update!(lot_type: lot_types(:residential))
    @odessa.household.update!(save_lot: @lot)

    get new_small_business_url(lot: @lot.id, from: "lot"), headers: MODAL
    assert_select "select[name='small_business[owner_id]'] option", "Odessa Hartwell"
    assert_select "select[name='small_business[owner_id]'] option", text: "Mira", count: 0
    assert_select "dialog select[name='small_business[location]']", 0
    assert_select "dialog select[name='small_business[save_lot_id]']", 0

    assert_no_difference("SmallBusiness.count") do
      post small_businesses_url, headers: MODAL, params: { from: "lot", lot: @lot.id, small_business: { name: "Stall", owner_id: sims(:mira).id } }
    end
    post small_businesses_url, params: { from: "lot", lot: @lot.id, small_business: { name: "Stall", owner_id: @odessa.id } }
    assert_redirected_to save_lot_url(@lot)
    assert SmallBusiness.last.location_home?

    get new_small_business_url(owner: @odessa.id), headers: MODAL
    assert_select "dialog select[name='small_business[location]'] option", 2
  end
end
