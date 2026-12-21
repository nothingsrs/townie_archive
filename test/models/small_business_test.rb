require "test_helper"

class SmallBusinessTest < ActiveSupport::TestCase
  setup do
    @save = game_saves(:one)
    @odessa = sims(:odessa)
    @lot = save_lots(:crick_cabana)
    @venue = LotType.create!(name: LotType::VENUE, category: "Businesses")
  end

  test "a home business follows its owner" do
    business = create(location: "home")
    assert_nil business.lot

    @odessa.household.update!(save_lot: @lot)
    assert_equal @lot, SmallBusiness.find(business.id).lot
    assert_equal [ business ], @lot.home_businesses.to_a
  end

  test "a separate business needs a venue, and each venue holds one" do
    assert_not build(location: "separate", save_lot_id: @lot.id).valid?

    @lot.update!(lot_type: @venue)
    business = create(location: "separate", save_lot: @lot)
    assert_equal business, @lot.reload.small_business
    assert_not build(location: "separate", save_lot: @lot).valid?
  end

  test "a home business changes a Residential home to Small Business Residential" do
    home_business_type
    @odessa.household.update!(save_lot: @lot)
    business = create(location: "home")
    assert_equal @lot, business.relabelled_home
    assert_equal LotType::HOME_BUSINESS, @lot.reload.lot_type.name

    business.update!(name: "Golden Thread")
    assert_nil business.relabelled_home
  end

  test "a separate business leaves the home alone" do
    home_business_type
    @odessa.household.update!(save_lot: @lot)
    create(location: "separate")
    assert_equal "Residential", @lot.reload.lot_type.name
  end

  test "a new home changes when the owner or their household moves in" do
    home_business_type
    create(location: "home")
    create(owner: sims(:mira), location: "home")

    sims(:mira).update!(household: @save.households.create!(name: "Mira's", save_lot: @lot))
    assert_equal LotType::HOME_BUSINESS, @lot.reload.lot_type.name

    Household.where(save_lot: @lot).destroy_all
    @lot.reload.update!(lot_type: lot_types(:residential))
    @odessa.household.update!(save_lot: @lot)
    assert_equal LotType::HOME_BUSINESS, @lot.reload.lot_type.name
  end

  test "other homes keep their type, and rentals don't allow home businesses" do
    home_business_type
    @odessa.household.update!(save_lot: @lot)
    @lot.update_columns(lot_type_id: LotType.create!(name: "Apartment", category: "Housing", residential: true).id)
    assert_not create(location: "home").home_not_allowed?
    assert_equal "Apartment", @lot.reload.lot_type.name

    @lot.update_columns(lot_type_id: lot_types(:rental).id)
    assert SmallBusiness.last.home_not_allowed?
  end

  test "can wait for a lot" do
    assert build(location: "separate").valid?
  end

  test "moving home lets go of the venue" do
    @lot.update!(lot_type: @venue)
    business = create(location: "separate", save_lot: @lot)
    business.update!(location: "home")
    assert_nil business.reload.save_lot
  end

  test "the owner must be in the same save" do
    assert_not build(owner: sims(:other_player)).valid?
    assert_not @save.small_businesses.new(name: "Nobody's shop").valid?
  end

  test "changing the venue's lot type keeps the business without a lot" do
    @lot.update!(lot_type: @venue)
    business = create(location: "separate", save_lot: @lot)

    @lot.update!(name: "Corner shop")
    assert_equal @lot, business.reload.save_lot
    @lot.update!(lot_type: lot_types(:gym))
    assert_nil business.reload.save_lot
  end

  test "goes with its owner, or with the save" do
    create
    assert_difference("SmallBusiness.count", -1) { @odessa.destroy! }

    create(owner: sims(:mira))
    assert_difference("SmallBusiness.count", -1) { @save.reload.destroy! }
  end

  private

  def home_business_type = LotType.create!(name: LotType::HOME_BUSINESS, category: "Housing", residential: true)
  def build(**attributes) = @save.small_businesses.new({ name: "Silver Thread", owner: @odessa }.merge(attributes))
  def create(**attributes) = build(**attributes).tap(&:save!)
end
